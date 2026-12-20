let package = "innoextract"

(* A package's places for a command, the person's and the system's. *)
let command () =
  List.find_opt Sys.file_exists
    (List.map
       (fun folder -> Filename.concat folder "innoextract")
       [
         "/boot/home/config/non-packaged/bin";
         "/boot/home/config/bin";
         "/boot/system/non-packaged/bin";
         "/boot/system/bin";
       ])

let is_installer path =
  String.equal (String.lowercase_ascii (Filename.extension path)) ".exe"

type error =
  | Missing_part of string
  | Not_an_installer
  | Another_game
  | Failed of string

let error_to_string = function
  | Missing_part name ->
      Printf.sprintf
        "its other part, %s, is not beside it. Download that too, and put both \
         in one folder"
        name
  | Not_an_installer -> "it is not an installer Games can unpack"
  | Another_game -> "it is the installer of another game"
  | Failed why -> why

let ( let* ) = Result.bind

let contains ~sub text =
  let n = String.length sub and m = String.length text in
  let rec from i =
    i + n <= m && (String.equal (String.sub text i n) sub || from (i + 1))
  in
  from 0

(* innoextract's words for what went wrong, in English alone. *)
let error_of_output output =
  let lines = String.split_on_char '\n' output in
  let line_with sub = List.find_opt (contains ~sub) lines in
  match line_with "could not open slice" with
  | Some line -> (
      match String.split_on_char '"' line with
      | _ :: part :: _ -> Missing_part part
      | [ _ ] | [] -> Failed (String.trim line))
  | None ->
      if Option.is_some (line_with "Not a supported Inno Setup installer") then
        Not_an_installer
      else
        let said =
          List.filter
            (fun line ->
              not
                (String.equal line ""
                || String.starts_with ~prefix:"Warning:" line
                || String.starts_with ~prefix:"Done with" line))
            (List.map String.trim lines)
        in
        Failed
          (match said with
          | [] -> "innoextract failed, and did not say why"
          | _ :: _ -> String.concat " " said)

let storage f =
  match f () with
  | value -> Ok value
  | exception Sys_error why -> Error (Failed why)
  | exception Unix.Unix_error (e, _, _) -> Error (Failed (Unix.error_message e))

(* Runs innoextract, and gives what it printed. *)
let run ~command ~pause ~log arguments =
  let* pid =
    storage (fun () ->
        let out =
          Unix.openfile log [ O_WRONLY; O_CREAT; O_TRUNC; O_CLOEXEC ] 0o644
        in
        Fun.protect
          ~finally:(fun () -> Unix.close out)
          (fun () ->
            Unix.create_process command
              (Array.of_list (command :: arguments))
              Unix.stdin out out))
  in
  (* A signal, as that of the child's own end, may come in the middle. *)
  let rec ended flags =
    match Unix.waitpid flags pid with
    | 0, _ -> None
    | _, status -> Some status
    | exception Unix.Unix_error (EINTR, _, _) -> ended flags
  in
  let rec wait () =
    match ended [ WNOHANG ] with
    | Some status -> status
    | None ->
        pause ();
        wait ()
  in
  let status =
    try wait ()
    with cancelled ->
      let trace = Printexc.get_raw_backtrace () in
      Unix.kill pid Sys.sigkill;
      ignore (ended [] : Unix.process_status option);
      Printexc.raise_with_backtrace cancelled trace
  in
  let* output =
    storage (fun () -> In_channel.with_open_bin log In_channel.input_all)
  in
  match status with
  | WEXITED 0 -> Ok output
  | WEXITED _ | WSIGNALED _ | WSTOPPED _ -> Error (error_of_output output)

(* A line a language: its name in the installer, as [en-US] or [english], after
   a dash in some versions. *)
let english languages =
  List.find_map
    (fun line ->
      let line = String.trim line in
      let name =
        if String.starts_with ~prefix:"- " line then
          String.sub line 2 (String.length line - 2)
        else line
      in
      let until c name =
        match String.index_opt name c with
        | Some stop -> String.sub name 0 stop
        | None -> name
      in
      let name = until ':' (until ' ' name) in
      if String.starts_with ~prefix:"en" (String.lowercase_ascii name) then
        Some name
      else None)
    (String.split_on_char '\n' languages)

let is_folder path =
  match Unix.lstat path with
  | { st_kind = S_DIR; _ } -> true
  | _ -> false
  | exception Unix.Unix_error _ -> false

let rec remove path =
  if is_folder path then begin
    Array.iter
      (fun name -> remove (Filename.concat path name))
      (Sys.readdir path);
    Sys.rmdir path
  end
  else if Sys.file_exists path then Sys.remove path

(* The nearest folder that has the file: an installer's own folder, or one in
   it, as [app]. *)
let folder_with check folder =
  let wanted = String.lowercase_ascii check in
  let rec look = function
    | [] -> None
    | folders -> (
        let has folder =
          Array.exists
            (fun name -> String.equal (String.lowercase_ascii name) wanted)
            (Sys.readdir folder)
        in
        let within folder =
          List.filter is_folder
            (List.map (Filename.concat folder)
               (Array.to_list (Sys.readdir folder)))
        in
        match List.find_opt has folders with
        | Some folder -> Some folder
        | None -> look (List.concat_map within folders))
  in
  look [ folder ]

(* Into a folder that may be there already, with saves in it. *)
let rec move ~from ~into =
  if is_folder from && is_folder into then
    Array.iter
      (fun name ->
        move ~from:(Filename.concat from name) ~into:(Filename.concat into name))
      (Sys.readdir from)
  else Sys.rename from into

let rec copy ~from ~into =
  if Sys.is_directory from then begin
    Sys.mkdir into 0o755;
    Array.iter
      (fun name ->
        copy ~from:(Filename.concat from name) ~into:(Filename.concat into name))
      (Sys.readdir from)
  end
  else
    In_channel.with_open_bin from (fun ic ->
        Out_channel.with_open_bin into (fun oc ->
            let chunk = Bytes.create (64 * 1024) in
            let rec loop () =
              match In_channel.input ic chunk 0 (Bytes.length chunk) with
              | 0 -> Out_channel.flush oc
              | n ->
                  Out_channel.output oc chunk 0 n;
                  loop ()
            in
            loop ()))

(* Beside [into], where files are made ready, so that they are then moved and
   not copied. *)
let workplace into = into ^ ".unpacking"

let copy_folder ~from ~into =
  let work = workplace into in
  let copied =
    storage (fun () ->
        remove work;
        copy ~from ~into:work;
        move ~from:work ~into)
  in
  (match storage (fun () -> remove work) with Ok () | Error _ -> ());
  Result.map_error error_to_string copied

let unpack ~command ~pause ~check ~into installer =
  let work = workplace into in
  let files = Filename.concat work "files" in
  let log = Filename.concat work "log" in
  let* () =
    storage (fun () ->
        remove work;
        Sys.mkdir work 0o755;
        Sys.mkdir files 0o755)
  in
  Fun.protect
    ~finally:(fun () ->
      match storage (fun () -> remove work) with Ok () | Error _ -> ())
    (fun () ->
      let* languages =
        run ~command ~pause ~log
          [ "--silent"; "--list-languages"; "--"; installer ]
      in
      let language =
        match english languages with
        | Some name -> [ "--language"; name ]
        | None -> []
      in
      let* (_ : string) =
        run ~command ~pause ~log
          ([ "--silent"; "--exclude-temp"; "--output-dir"; files ]
          @ language @ [ "--"; installer ])
      in
      let* found = storage (fun () -> folder_with check files) in
      match found with
      | None -> Error Another_game
      | Some folder -> storage (fun () -> move ~from:folder ~into))
