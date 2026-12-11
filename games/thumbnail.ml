module Download = Guitype.Download

type kind = Boxart | Snap | Title

let repository = "https://raw.githubusercontent.com/libretro-thumbnails"

let folder_of = function
  | Boxart -> ("Named_Boxarts", "Covers")
  | Snap -> ("Named_Snaps", "Snaps")
  | Title -> ("Named_Titles", "Titles")

(* libretro names a picture after the game, these characters made "_". *)
let file_name name =
  String.map
    (fun c -> if String.contains "&*/:`<>?\\|\"" c then '_' else c)
    name
  ^ ".png"

(* As curl_easy_escape: every byte but letters, digits and "-._~". *)
let escape name =
  let b = Buffer.create (String.length name * 3) in
  String.iter
    (fun c ->
      match c with
      | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '-' | '.' | '_' | '~' ->
          Buffer.add_char b c
      | c -> Buffer.add_string b (Printf.sprintf "%%%02X" (Char.code c)))
    name;
  Buffer.contents b

let url (console : Console.t) kind ~name =
  let remote, _ = folder_of kind in
  Printf.sprintf "%s/%s/master/%s/%s" repository console.thumbnails remote
    (escape (file_name name))

let file ~cache (console : Console.t) kind ~name =
  let _, local = folder_of kind in
  Filename.concat
    (Filename.concat (Filename.concat cache local) console.id)
    (file_name name)

let rec make_folder path =
  if not (Sys.file_exists path) then begin
    make_folder (Filename.dirname path);
    match Sys.mkdir path 0o755 with () -> () | exception Sys_error _ -> ()
  end

let fetch ~url file =
  if Sys.file_exists file then Ok ()
  else begin
    make_folder (Filename.dirname file);
    match Download.file ~url file with
    | Ok Fetched -> Ok ()
    | Ok Not_found -> (
        match Out_channel.with_open_bin file (fun _ -> ()) with
        | () -> Ok ()
        | exception Sys_error message -> Error (`Download message))
    | Error _ as e -> e
  end

let picture file =
  match (Unix.stat file).st_size with
  | 0 -> None
  | _ -> Some file
  | exception Unix.Unix_error _ -> None
