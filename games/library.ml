module Message = Guitype_haiku.Message

type error = [ `Not_a_game | `Game_file of string ]

let error_to_string : error -> string = function
  | `Not_a_game -> "It is not a game Games plays."
  | `Game_file message -> message

(* Larger files are not a console's game: the Mega Drive's largest are 5
   MiB, and a file read whole must fit in memory. *)
let largest_game = 64 * 1024 * 1024

let crc_table =
  Array.init 256 (fun n ->
      let rec step c k =
        if k = 0 then c
        else
          step
            (if c land 1 = 1 then 0xEDB88320 lxor (c lsr 1) else c lsr 1)
            (k - 1)
      in
      step n 8)

(* What the file of an NES game begins with, for emulators: its cartridge
   has none of it, and the database goes by the cartridge. *)
let without_header data =
  let length = 16 in
  if String.starts_with ~prefix:"NES\x1a" data && String.length data >= length
  then String.sub data length (String.length data - length)
  else data

(* A Nintendo 64 game's bytes are in the order the machine that copied it had
   them, which its first four tell: the database goes by pairs swapped. *)
let in_pairs_swapped data =
  let moved place =
    String.mapi
      (fun i byte ->
        let from = place i in
        if from < String.length data then data.[from] else byte)
      data
  in
  if String.starts_with ~prefix:"\x80\x37\x12\x40" data then
    moved (fun i -> i lxor 1)
  else if String.starts_with ~prefix:"\x40\x12\x37\x80" data then
    moved (fun i -> i lxor 2)
  else data

let crc data =
  let c =
    String.fold_left
      (fun c byte -> crc_table.(c lxor Char.code byte land 0xFF) lxor (c lsr 8))
      0xFFFFFFFF
      (in_pairs_swapped (without_header data))
  in
  Printf.sprintf "%08X" (c lxor 0xFFFFFFFF)

let read path =
  match In_channel.with_open_bin path In_channel.input_all with
  | data -> Ok data
  | exception Sys_error message -> Error (`Game_file message)

let size path =
  match (Unix.stat path).st_size with
  | n -> Some n
  | exception Unix.Unix_error _ -> None

let stem path = Filename.remove_extension (Filename.basename path)

let identify database path =
  match (Console.of_file path, size path) with
  | None, _ | _, None -> Error `Not_a_game
  | Some _, Some n when n = 0 || n > largest_game -> Error `Not_a_game
  | Some console, Some _ -> (
      match read path with
      | Error _ as e -> e
      | Ok data -> (
          let crc = crc data in
          let game : Game.t =
            {
              path;
              kind = Console { console; crc };
              name = stem path;
              title = "";
              developer = "";
              publisher = "";
              genre = "";
              date = "";
              description = "";
            }
          in
          match Database.find database console ~crc with
          | None -> Ok game
          | Some e ->
              Ok
                {
                  game with
                  name = e.name;
                  title = e.title;
                  developer = e.developer;
                  publisher = e.publisher;
                  genre = e.genre;
                  date = e.date;
                  description = e.description;
                }))

(* Copied whole or not at all: a copy cut short is removed. *)
let copy ~from ~into =
  let chunk = Bytes.create (64 * 1024) in
  let copy_all ic oc =
    let rec loop () =
      match In_channel.input ic chunk 0 (Bytes.length chunk) with
      (* Heard here, as one that only its closing refuses would not be. *)
      | 0 -> Out_channel.flush oc
      | n ->
          Out_channel.output oc chunk 0 n;
          loop ()
    in
    loop ()
  in
  match
    In_channel.with_open_bin from (fun ic ->
        Out_channel.with_open_gen
          [ Open_wronly; Open_creat; Open_excl; Open_binary ] 0o644 into
          (fun oc -> copy_all ic oc))
  with
  | () -> Ok ()
  | exception Sys_error message ->
      (match Sys.remove into with () -> () | exception Sys_error _ -> ());
      Error (`Game_file message)

let rec make_folder path =
  if not (Sys.file_exists path) then begin
    make_folder (Filename.dirname path);
    match Sys.mkdir path 0o755 with () -> () | exception Sys_error _ -> ()
  end

let starts_with ~prefix s = String.starts_with ~prefix s

let adopt ~folder (game : Game.t) =
  match game.kind with
  | Native _ -> Ok game
  | Console { console; crc = game_crc } ->
      let into = Filename.concat folder console.name in
      if starts_with ~prefix:(into ^ "/") game.path then Ok game
      else begin
        make_folder into;
        let leaf = Filename.basename game.path in
        let extension = Filename.extension leaf in
        let named i =
          if i = 1 then leaf
          else
            Printf.sprintf "%s %d%s"
              (Filename.remove_extension leaf)
              i extension
        in
        let rec try_name i =
          let copy_path = Filename.concat into (named i) in
          if not (Sys.file_exists copy_path) then
            match copy ~from:game.path ~into:copy_path with
            | Ok () -> Ok { game with path = copy_path }
            | Error _ as e -> e
          else
            match read copy_path with
            | Ok data when String.equal (crc data) game_crc ->
                Ok { game with path = copy_path }
            | Ok _ | Error _ -> try_name (i + 1)
        in
        try_name 1
      end

module Paths = Set.Make (String)

let added library games =
  let paths = List.map (fun (g : Game.t) -> g.path) library in
  let _, added =
    List.fold_left
      (fun (known, added) (g : Game.t) ->
        if Paths.mem g.path known then (known, added)
        else (Paths.add g.path known, g :: added))
      (Paths.of_list paths, [])
      games
  in
  List.rev added

(* Deeper than this is not a folder of games but a disk's. *)
let folder_depth = 8

let files paths =
  let rec walk depth path found =
    match Sys.is_directory path with
    | false -> path :: found
    | true when depth >= folder_depth -> found
    | true -> (
        match Sys.readdir path with
        | names ->
            Array.sort String.compare names;
            Array.fold_left
              (fun found name ->
                walk (depth + 1) (Filename.concat path name) found)
              found names
        | exception Sys_error _ -> found)
    | exception Sys_error _ -> found
  in
  List.rev (List.fold_left (fun found path -> walk 0 path found) [] paths)

let string name (m : Message.t) =
  match Message.find name m with
  | String s :: _ -> s
  | (Int32 _ | Int64 _ | Bool _ | Float _ | Rect _ | Message _) :: _ | [] -> ""

let of_message (library : Message.t) =
  List.filter_map
    (fun (value : Message.value) ->
      match value with
      | Message m -> (
          match Console.of_id (string "system" m) with
          | None -> None
          | Some console ->
              Some
                ({
                   path = string "path" m;
                   kind = Console { console; crc = string "crc" m };
                   name = string "name" m;
                   title = string "title" m;
                   developer = string "developer" m;
                   publisher = string "publisher" m;
                   genre = string "genre" m;
                   date = string "date" m;
                   description = string "description" m;
                 }
                  : Game.t))
      | String _ | Int32 _ | Int64 _ | Bool _ | Float _ | Rect _ -> None)
    (Message.find "game" library)

let to_message games : Message.t =
  List.filter_map
    (fun (g : Game.t) ->
      match g.kind with
      | Native _ -> None
      | Console { console; crc } ->
          Some
            ( "game",
              Message.Message
                [
                  ("path", String g.path);
                  ("system", String console.id);
                  ("crc", String crc);
                  ("name", String g.name);
                  ("title", String g.title);
                  ("developer", String g.developer);
                  ("publisher", String g.publisher);
                  ("genre", String g.genre);
                  ("date", String g.date);
                  ("description", String g.description);
                ] ))
    games
