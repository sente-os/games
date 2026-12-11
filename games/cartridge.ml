module Haiku = Guitype.Haiku
module Message = Haiku.Message

type folders = { settings : string; data : string; cache : string }

let storage f =
  match f () with
  | v -> Ok v
  | exception Sys_error m -> Error (`Storage m)
  | exception Unix.Unix_error (e, _, _) ->
      Error (`Storage (Unix.error_message e))

let rec remove_tree path =
  if Sys.is_directory path then begin
    Array.iter
      (fun name -> remove_tree (Filename.concat path name))
      (Sys.readdir path);
    Sys.rmdir path
  end
  else Sys.remove path

let ( let* ) = Result.bind

let move folders ~game_type =
  let old_in root = Filename.concat root "Cartridge"
  and ours_in root = Filename.concat root "Games" in
  if
    (not (Sys.file_exists (old_in folders.settings)))
    || Sys.file_exists (ours_in folders.settings)
  then Ok ()
  else
    let* () =
      storage (fun () ->
          List.iter
            (fun root ->
              if
                Sys.file_exists (old_in root)
                && not (Sys.file_exists (ours_in root))
              then Sys.rename (old_in root) (ours_in root))
            [ folders.settings; folders.data; folders.cache ];
          let players = Filename.concat (ours_in folders.cache) "Players" in
          if Sys.file_exists players then remove_tree players)
    in
    let file = Filename.concat (ours_in folders.settings) "Library" in
    if not (Sys.file_exists file) then Ok ()
    else
      let* library = Haiku.Message.read file in
      let before = old_in folders.data ^ "/"
      and after = ours_in folders.data ^ "/" in
      let moved path =
        if String.starts_with ~prefix:before path then
          after
          ^ String.sub path (String.length before)
              (String.length path - String.length before)
        else path
      in
      let games =
        List.map
          (fun (g : Game.t) -> { g with path = moved g.path })
          (Library.of_message library)
      in
      let* () = Haiku.Message.write file (Library.to_message games) in
      let* () =
        match Message.find "frame" library with
        | (Rect _ as frame) :: _ ->
            let settings = Filename.concat folders.settings "Games settings" in
            if Sys.file_exists settings then Ok ()
            else Haiku.Message.write settings [ ("main window frame", frame) ]
        | (String _ | Int32 _ | Int64 _ | Bool _ | Float _ | Message _) :: _
        | [] ->
            Ok ()
      in
      (* A game whose file is gone keeps no type, and the rest go on. *)
      List.iter
        (fun (g : Game.t) ->
          match Haiku.File_type.set ~type_:game_type g.path with
          | Ok () | Error (`Storage _) -> ())
        games;
      Ok ()
