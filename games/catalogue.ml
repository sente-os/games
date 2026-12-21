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

(* As scripts/launchbox.py writes a line break in a value. *)
let unescape text =
  let b = Buffer.create (String.length text) in
  let n = String.length text in
  let rec copy i =
    if i < n then
      if i + 1 < n && Char.equal text.[i] '\\' && Char.equal text.[i + 1] 'n'
      then begin
        Buffer.add_char b '\n';
        copy (i + 2)
      end
      else begin
        Buffer.add_char b text.[i];
        copy (i + 1)
      end
  in
  copy 0;
  Buffer.contents b

let info_of_string text =
  List.filter_map
    (fun line ->
      match String.index_opt line '\t' with
      | None | Some 0 -> None
      | Some tab ->
          Some
            ( String.sub line 0 tab,
              unescape
                (String.sub line (tab + 1) (String.length line - tab - 1)) ))
    (String.split_on_char '\n' text)

let read_file path =
  match In_channel.with_open_bin path In_channel.input_all with
  | text -> Some text
  | exception Sys_error _ -> None

let words text =
  List.filter (fun w -> not (String.equal w "")) (String.split_on_char ' ' text)

let game ~folder ~programs package =
  let path = Filename.concat folder package in
  let info =
    Option.fold ~none:[] ~some:info_of_string
      (read_file (Filename.concat path "info"))
  in
  let field key = Option.value (List.assoc_opt key info) ~default:"" in
  let optional key = match field key with "" -> None | value -> Some value in
  match (optional "signature", optional "program") with
  | None, _ | _, None -> None
  | Some signature, Some program ->
      let title = field "title" in
      Some
        ({
           path;
           kind =
             Native
               {
                 package;
                 program = Filename.concat programs program;
                 signature;
                 data = optional "data";
                 data_check = optional "data-check";
                 data_help = optional "data-help";
                 gog = optional "gog";
                 downloads =
                   List.filter_map
                     (fun (key, value) ->
                       if String.equal key "download" then
                         Downloads.file_of_string value
                       else None)
                     info;
                 pictures = words (field "pictures");
                 window = words (field "window");
                 full_screen = words (field "full-screen");
               };
           name = (match title with "" -> package | title -> title);
           title;
           developer = field "developer";
           publisher = field "publisher";
           genre = field "genre";
           date = field "released";
           description = field "description";
         }
          : Game.t)

let read ~folder ~programs =
  let index =
    Option.fold ~none:[] ~some:index_of_string
      (read_file (Filename.concat folder "index"))
  in
  List.filter_map (game ~folder ~programs) index

let available repository games =
  List.filter
    (fun (g : Game.t) ->
      match (g.kind, repository) with
      | Console _, (Repository.Disabled | Enabled _) | Native _, Disabled ->
          true
      | Native n, Enabled _ ->
          Repository.offers repository n.package || Sys.file_exists n.program)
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
            match
              fetch_file (package ^ "/info") (Filename.concat into "info")
            with
            | Error _ as e -> e
            | Ok () ->
                let info =
                  Option.fold ~none:[] ~some:info_of_string
                    (read_file (Filename.concat into "info"))
                in
                let pictures =
                  words
                    (Option.value (List.assoc_opt "pictures" info) ~default:"")
                in
                let rec pictures_of = function
                  | [] -> each rest
                  | name :: others -> (
                      let file = Filename.concat into name in
                      if String.contains name '/' || Sys.file_exists file then
                        pictures_of others
                      else
                        match fetch_file (package ^ "/" ^ name) file with
                        | Ok () -> pictures_of others
                        | Error _ as e -> e)
                in
                pictures_of pictures)
      in
      each index
