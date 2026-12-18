type file = {
  path : string;
  url : string;
  offset : int;
  size : int;
  digest : string;
  inflated : int option;
}

let within_folder path =
  Filename.is_relative path
  && not
       (List.exists
          (fun part -> List.mem part [ ""; "."; ".." ])
          (String.split_on_char '/' path))

let file_of_string text =
  let made path url offset size digest inflated =
    match (int_of_string_opt offset, int_of_string_opt size) with
    | Some offset, Some size when offset >= 0 && size > 0 && within_folder path
      ->
        Some { path; url; offset; size; digest; inflated }
    | (Some _ | None), (Some _ | None) -> None
  in
  match String.split_on_char ' ' text with
  | [ path; url; offset; size; digest ] -> made path url offset size digest None
  | [ path; url; offset; size; digest; inflated ] ->
      Option.bind (int_of_string_opt inflated) (fun inflated ->
          made path url offset size digest (Some inflated))
  | _ -> None

let total files = List.fold_left (fun sum f -> sum + f.size) 0 files

let missing ~folder files =
  List.filter
    (fun f -> not (Sys.file_exists (Filename.concat folder f.path)))
    files

type get =
  url:string ->
  offset:int ->
  length:int ->
  (string -> unit) ->
  (unit, [ `Lost of string | `Refused of string ]) result

let rec read_body body write =
  match Spindle_client.Body.read body with
  | Ok (`Data data) ->
      write data;
      read_body body write
  | Ok `End -> Ok ()
  | Error e -> Error (`Lost (Spindle_client.error_to_string e))

let web t ~url ~offset ~length write =
  let range =
    ("Range", Printf.sprintf "bytes=%d-%d" offset (offset + length - 1))
  in
  match
    Spindle_client.stream (Guitype_web.client t) ~decompress:false
      ~headers:[ range ] `GET url (fun response ->
        match Spindle_http.Status.to_int response.status with
        | 206 -> read_body response.body write
        | (408 | 429 | 500 | 502 | 503 | 504) as status ->
            Error (`Lost (Printf.sprintf "the server answered %d" status))
        | status ->
            Error (`Refused (Printf.sprintf "the server answered %d" status)))
  with
  | Ok ended -> ended
  | Error e -> Error (`Lost (Spindle_client.error_to_string e))

type error = [ `Files of string ]

let error_to_string (`Files why) = why
let tries = 5

let length path =
  match In_channel.with_open_bin path In_channel.length with
  | length -> Int64.to_int length
  | exception Sys_error _ -> 0

let remove path =
  match Sys.remove path with () -> () | exception Sys_error _ -> ()

let rec make_folder path =
  if not (Sys.file_exists path) then begin
    make_folder (Filename.dirname path);
    Sys.mkdir path 0o755
  end

(* What is left of the file, added to what there is of it. *)
let go_on ~get ~on_bytes part f =
  let had = length part in
  Out_channel.with_open_gen [ Open_append; Open_creat; Open_binary ] 0o644 part
    (fun out ->
      let there = ref had in
      get ~url:f.url ~offset:(f.offset + had) ~length:(f.size - had)
        (fun data ->
          Eio_unix.run_in_systhread (fun () ->
              Out_channel.output_string out data);
          there := !there + String.length data;
          on_bytes !there))

let rec whole ~get ~pause ~on_bytes ~tried part f =
  if length part > f.size then remove part;
  let had = length part in
  if had = f.size then Ok ()
  else
    let ended = go_on ~get ~on_bytes part f in
    let tried = if length part > had then 0 else tried + 1 in
    match ended with
    | Error (`Refused why) -> Error (`Files why)
    | Error (`Lost why) when tried >= tries -> Error (`Files why)
    | Ok () when tried >= tries -> Error (`Files "the server sent nothing")
    | Error (`Lost _) ->
        pause ();
        whole ~get ~pause ~on_bytes ~tried part f
    | Ok () -> whole ~get ~pause ~on_bytes ~tried part f

(* Deflated files are small: read and written at once. *)
let inflate path length =
  let data = In_channel.with_open_bin path In_channel.input_all in
  let from = De.bigstring_create (String.length data)
  and into = De.bigstring_create length in
  String.iteri (Bigarray.Array1.set from) data;
  match De.Inf.Ns.inflate from into with
  | Ok (_, written) when written = length ->
      Out_channel.with_open_bin path (fun out ->
          Out_channel.output_string out
            (String.init length (Bigarray.Array1.get into)));
      true
  | Ok _ | Error _ -> false

let finish part path f =
  let is_whole =
    Option.fold ~none:true ~some:(inflate part) f.inflated
    && String.equal f.digest
         (Digest.BLAKE256.to_hex (Digest.BLAKE256.file part))
  in
  if is_whole then Ok (Sys.rename part path)
  else begin
    remove part;
    Error (`Files (Filename.basename path ^ " came damaged"))
  end

let fetch ~get ~pause ~folder ~on_progress files =
  let wanted = missing ~folder files in
  let rec each before = function
    | [] -> Ok ()
    | f :: rest -> (
        let path = Filename.concat folder f.path in
        let part = path ^ ".part" in
        make_folder (Filename.dirname path);
        let on_bytes bytes = on_progress (before + bytes) in
        match whole ~get ~pause ~on_bytes ~tried:0 part f with
        | Error _ as e -> e
        | Ok () -> (
            match Eio_unix.run_in_systhread (fun () -> finish part path f) with
            | Error _ as e -> e
            | Ok () -> each (before + f.size) rest))
  in
  match each (total files - total wanted) wanted with
  | (Ok () | Error _) as ended -> ended
  | exception Sys_error why -> Error (`Files why)
