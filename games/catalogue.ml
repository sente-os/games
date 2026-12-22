let lines text = List.map String.trim (String.split_on_char '\n' text)

let base_url settings =
  List.find_map
    (fun line ->
      if String.starts_with ~prefix:"baseurl=" line then
        Some (String.trim (String.sub line 8 (String.length line - 8)))
      else None)
    (lines settings)

let index_of_string text =
  List.filter
    (fun package ->
      (not (String.equal package "")) && not (String.contains package '/'))
    (lines text)

let read_file path =
  match In_channel.with_open_bin path In_channel.input_all with
  | text -> Some text
  | exception Sys_error _ -> None

module J = Wiretype

(* A picture's name, which is fetched into the game's folder in the cache: a
   path elsewhere would write anywhere. *)
let name_shape =
  J.kind ~kind:"name"
    ~parse:(fun name ->
      if
        (not (List.mem name [ ""; "."; ".." ]))
        && not (String.contains name '/')
      then Ok name
      else Error "This must be a file's name, with no folder.")
    ~print:Fun.id J.string

type page = {
  title : string;
  description : string;
  developer : string; [@default ""]
  publisher : string; [@default ""]
  genre : string; [@default ""]
  released : Ptime.date option; [@with J.date]
  store : string option;
  cover : string option; [@with name_shape]
  background : string option; [@with name_shape]
  logo : string option; [@with name_shape]
  screenshots : string list; [@default []] [@with J.list name_shape]
}
[@@deriving wiretype]

(* A package's file in the registry: of what Bento shows, its title alone. *)
type entry = { title : string option; game : page option } [@@deriving wiretype]

type data = {
  name : string;
  check : string option;
  help : string option;
  downloads : Downloads.file list; [@default []]
}
[@@deriving wiretype]

type run = {
  program : string;
  signature : string;
  window : string list; [@default []]
  full_screen : string list; [@default []]
  data : data option;
}
[@@deriving wiretype] [@@rename_all kebab]

let decode shape path =
  Option.bind (read_file path) (fun text ->
      Result.to_option (J.Toml.decode shape text))

let entry_of ~folder package =
  decode entry_shape (Filename.concat folder (package ^ ".toml"))

let page_of ~folder package =
  Option.bind (entry_of ~folder package) (fun (e : entry) -> e.game)

let run_of ~programs package =
  let games = Filename.concat programs "games" in
  Option.map
    (fun (r : run) : Game.run ->
      {
        program = Filename.concat games r.program;
        signature = r.signature;
        window = r.window;
        full_screen = r.full_screen;
        data = Option.map (fun (d : data) -> d.name) r.data;
        data_check = Option.bind r.data (fun (d : data) -> d.check);
        data_help = Option.bind r.data (fun (d : data) -> d.help);
        downloads =
          Option.fold ~none:[] ~some:(fun (d : data) -> d.downloads) r.data;
      })
    (decode run_shape (Filename.concat games (package ^ ".toml")))

let game ~folder ~programs package =
  let path = Filename.concat folder package in
  let entry = entry_of ~folder:path package in
  let page = Option.bind entry (fun (e : entry) -> e.game) in
  match (page, run_of ~programs package) with
  | None, None -> None
  | page, run ->
      let picture name =
        Option.bind name (fun name ->
            let file = Filename.concat path name in
            if Sys.file_exists file then Some file else None)
      in
      let text f = Option.fold ~none:"" ~some:f page in
      let pictures f =
        Option.fold ~none:None ~some:(fun p -> picture (f p)) page
      in
      Some
        ({
           path;
           kind =
             Native
               {
                 package;
                 engine =
                   (match
                      (Option.bind entry (fun (e : entry) -> e.title), page)
                    with
                   | Some own, Some p when not (String.equal own p.title) ->
                       Some own
                   | (Some _ | None), (Some _ | None) -> None);
                 store = Option.bind page (fun (p : page) -> p.store);
                 cover = pictures (fun (p : page) -> p.cover);
                 background = pictures (fun (p : page) -> p.background);
                 logo = pictures (fun (p : page) -> p.logo);
                 screenshots =
                   Option.fold ~none:[]
                     ~some:(fun (p : page) ->
                       List.map (fun s -> picture (Some s)) p.screenshots)
                     page;
                 run;
               };
           name = (match text (fun p -> p.title) with "" -> package | t -> t);
           title = text (fun p -> p.title);
           developer = text (fun p -> p.developer);
           publisher = text (fun p -> p.publisher);
           genre = text (fun p -> p.genre);
           date =
             text (fun p ->
                 Option.fold ~none:""
                   ~some:(fun (y, m, d) ->
                     Printf.sprintf "%04d-%02d-%02d" y m d)
                   p.released);
           description = String.trim (text (fun p -> p.description));
         }
          : Game.t)

(* Those installed whose package the index does not name, as when the store
   was never reached: each plays all the same, known by its package. *)
let installed_only ~programs index =
  match Sys.readdir (Filename.concat programs "games") with
  | names ->
      List.sort String.compare
        (List.filter_map
           (fun name ->
             match Filename.chop_suffix_opt ~suffix:".toml" name with
             | Some package when not (List.mem package index) -> Some package
             | Some _ | None -> None)
           (Array.to_list names))
  | exception Sys_error _ -> []

let read ~folder ~programs =
  let index =
    Option.fold ~none:[] ~some:index_of_string
      (read_file (Filename.concat folder "index"))
  in
  List.filter_map (game ~folder ~programs)
    (index @ installed_only ~programs index)

let available repository games =
  List.filter
    (fun (g : Game.t) ->
      match (g.kind, repository) with
      | Console _, (Repository.Disabled | Enabled _) | Native _, Disabled ->
          true
      | Native n, Enabled _ ->
          Repository.offers repository n.package || Option.is_some n.run)
    games

let make_folder path =
  match Sys.mkdir path 0o755 with () -> () | exception Sys_error _ -> ()

let fetch web ~url ~cache =
  let url = url ^ "/games" in
  let fetch_file name into =
    match Guitype_web.download web ~url:(url ^ "/" ^ name) into with
    | Ok (Fetched | Not_found) -> Ok ()
    | Error _ as e -> e
  in
  make_folder cache;
  match fetch_file "index" (Filename.concat cache "index") with
  | Error _ as e -> e
  | Ok () ->
      let index =
        Option.fold ~none:[] ~some:index_of_string
          (read_file (Filename.concat cache "index"))
      in
      let rec each = function
        | [] -> Ok ()
        | package :: rest -> (
            let into = Filename.concat cache package in
            make_folder into;
            let file = package ^ ".toml" in
            match
              fetch_file (package ^ "/" ^ file) (Filename.concat into file)
            with
            | Error _ as e -> e
            | Ok () ->
                let pictures =
                  match page_of ~folder:into package with
                  | None -> []
                  | Some p ->
                      List.filter_map Fun.id [ p.cover; p.background; p.logo ]
                      @ p.screenshots
                in
                (* A picture is named by its content, so one its page no longer
                   names is an old one, and goes. *)
                let keep = file :: pictures in
                Array.iter
                  (fun name ->
                    if not (List.mem name keep) then
                      try Sys.remove (Filename.concat into name)
                      with Sys_error _ -> ())
                  (try Sys.readdir into with Sys_error _ -> [||]);
                let rec pictures_of = function
                  | [] -> each rest
                  | name :: others -> (
                      let file = Filename.concat into name in
                      if Sys.file_exists file then pictures_of others
                      else
                        match fetch_file (package ^ "/" ^ name) file with
                        | Ok () -> pictures_of others
                        | Error _ as e -> e)
                in
                pictures_of pictures)
      in
      each index
