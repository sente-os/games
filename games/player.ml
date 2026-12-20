module Haiku = Guitype_haiku

let base = "application/x-vnd.sente-games-player"

(* FNV-1a, 32 bits: short, and the same on every computer. *)
let signature path =
  let hash =
    String.fold_left
      (fun h c -> h lxor Char.code c * 16777619 land 0xFFFFFFFF)
      2166136261 path
  in
  Printf.sprintf "%s-%08x" base hash

let modified path =
  match Unix.stat path with
  | s -> Some (Float.to_int s.st_mtime)
  | exception Unix.Unix_error _ -> None

let copy ~player ~folder ~name ~signature =
  let hash =
    match String.rindex_opt signature '-' with
    | Some i -> String.sub signature (i + 1) (String.length signature - i - 1)
    | None -> signature
  in
  let into = Filename.concat folder hash in
  let path =
    Filename.concat into (String.map (function '/' -> '-' | c -> c) name)
  in
  let storage f =
    match f () with
    | v -> Ok v
    | exception Sys_error m -> Error (`Storage m)
    | exception Unix.Unix_error (e, _, _) ->
        Error (`Storage (Unix.error_message e))
  in
  match (modified player, modified path) with
  | None, _ -> Error (`Storage ("No player at " ^ player))
  | Some built, Some copied when built = copied -> Ok path
  | Some built, (Some _ | None) -> (
      let made =
        storage (fun () ->
            if not (Sys.file_exists folder) then Sys.mkdir folder 0o755;
            if not (Sys.file_exists into) then Sys.mkdir into 0o755;
            (* Any other file in the folder is the player under an older title. *)
            Array.iter
              (fun old -> Sys.remove (Filename.concat into old))
              (Sys.readdir into);
            In_channel.with_open_bin player (fun ic ->
                Out_channel.with_open_gen
                  [ Open_wronly; Open_creat; Open_trunc; Open_binary ]
                  0o755 path (fun oc ->
                    Out_channel.output_string oc (In_channel.input_all ic);
                    Out_channel.flush oc)))
      in
      match made with
      | Error _ as e -> e
      | Ok () -> (
          match Haiku.App_file.set_signature ~signature path with
          | Error _ as e -> e
          | Ok () ->
              let time = Float.of_int built in
              storage (fun () -> Unix.utimes path time time)
              |> Result.map (fun () -> path)))
