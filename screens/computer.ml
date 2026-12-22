module G = Games
module Haiku = Guitype_haiku
module P = Haiku.Package_kit
module Files = Guitype.Files
module Program = Guitype.Program

type folders = {
  settings : string;
  games : string;
  cache : string;
  data : string;
  programs : string;
  installed : string;
}

type packages = {
  repositories : unit -> (P.repository list, P.error) result;
  installed : unit -> (P.package list, P.error) result;
  change :
    P.change ->
    string list ->
    confirm:(P.plan -> bool) ->
    on_progress:(P.progress -> unit) ->
    (unit, [ P.error | `Declined ]) result;
  refresh : string -> (unit, P.error) result;
  add_repository : string -> (string, P.error) result;
  remove_repository : string -> (unit, P.error) result;
  known : unit -> (string * string) list;
  keep_known : (string * string) list -> (unit, string) result;
  has_emulator : G.Emulator.t -> bool;
  unpacker : unit -> string option;
  changed : unit -> (string * float) list;
}

type web = {
  catalogue : url:string -> cache:string -> (unit, Guitype_web.error) result;
  picture : url:string -> string -> (unit, Guitype_web.error) result;
  piece : G.Downloads.get;
}

type programs = {
  activate : string -> bool;
  start : arguments:string list -> string -> (unit, Program.error) result;
  send :
    string ->
    name:string ->
    Guitype.Message.t ->
    (unit, Program.delivery) result;
  player : name:string -> signature:string -> (string, Haiku.error) result;
  open_url : string -> (unit, Program.error) result;
}

type files = {
  trash : string -> (unit, Files.error) result;
  reveal : string -> (unit, Files.error) result;
  set_cover : string -> picture:string -> unit;
}

type t = {
  folders : folders;
  packages : packages;
  web : web;
  programs : programs;
  files : files;
  notify : id:string -> string -> unit;
  clock : Eio.Time.Mono.ty Eio.Resource.t;
}

let player (f : folders) = Filename.concat f.data "Player"

let known_file () =
  Result.map
    (fun settings -> Filename.concat settings "Repositories_settings")
    (Files.folder Settings)

let known () =
  match Result.bind (known_file ()) Haiku.Message.read with
  | Error (`Storage _) -> []
  | Ok message ->
      let strings field =
        List.filter_map
          (function
            | Haiku.Message.String s -> Some s
            | Int32 _ | Int64 _ | Bool _ | Float _ | Rect _ | Message _ -> None)
          (Haiku.Message.find field message)
      in
      List.of_seq
        (Seq.zip
           (List.to_seq (strings "repo_name"))
           (List.to_seq (strings "repo_url")))

let keep_known known =
  let others =
    match Result.bind (known_file ()) Haiku.Message.read with
    | Error (`Storage _) -> []
    | Ok message ->
        List.filter
          (fun (field, _) ->
            not (String.equal field "repo_name" || String.equal field "repo_url"))
          message
  in
  let strings field pick =
    List.map
      (fun repository -> (field, Haiku.Message.String (pick repository)))
      known
  in
  Result.map_error Haiku.error_to_string
    (Result.bind (known_file ()) (fun file ->
         Haiku.Message.write file
           (others @ strings "repo_name" fst @ strings "repo_url" snd)))

(* Where the system keeps a copy of each repository it has, one file each. *)
let repositories_cache = "/boot/system/cache/package-repositories"

(* A repository added, deleted, enabled or refreshed, by pkgman or Bento,
   rewrites its file in the system's cache of them. A package installed or
   uninstalled adds or takes its file from one of the folders of packages,
   which changes its time. *)
let changed fs () =
  let time name path =
    match Eio.Path.stat ~follow:true path with
    | exception Eio.Io _ -> None
    | stat -> Some (name, stat.mtime)
  in
  let cache = Eio.Path.(fs / repositories_cache) in
  let repositories =
    match Eio.Path.read_dir cache with
    | exception Eio.Io _ -> []
    | names ->
        List.filter_map (fun name -> time name Eio.Path.(cache / name)) names
  in
  List.filter_map
    (fun folder -> time folder Eio.Path.(fs / folder))
    [ "/boot/system/packages"; "/boot/home/config/packages" ]
  @ repositories

let set_cover path ~picture =
  if not (Haiku.Thumbnail.valid path) then
    match Haiku.Thumbnail.set path ~picture with
    | Ok () -> ()
    | Error e ->
        Logging.warn (fun m ->
            m "could not give %s its cover: %s" path (Haiku.error_to_string e))

let notify ~id text =
  match Guitype.Notification.show ~id ~title:"Games" text with
  | Ok () -> ()
  | Error e ->
      Logging.warn (fun m ->
          m "could not say “%s”: %s" text
            (Guitype.Notification.error_to_string e))

let this ~fs ~mono_clock ~web (folders : folders) =
  {
    folders;
    packages =
      {
        repositories = P.repositories;
        installed = P.installed;
        change =
          (fun change names ~confirm ~on_progress ->
            P.change change names ~confirm ~on_progress);
        refresh = P.refresh;
        add_repository = P.add_repository;
        remove_repository = P.remove_repository;
        known;
        keep_known;
        has_emulator = G.Emulator.installed;
        unpacker = G.Installer.command;
        changed = changed fs;
      };
    web =
      {
        catalogue = G.Catalogue.fetch web;
        picture = G.Thumbnail.fetch web;
        piece = G.Downloads.web web;
      };
    programs =
      {
        activate = Program.activate;
        start = (fun ~arguments path -> Program.start ~arguments path);
        send = Program.send;
        player =
          G.Player.copy ~player:(player folders)
            ~folder:(Filename.concat folders.cache "Players");
        open_url = Program.open_url;
      };
    files = { trash = Files.trash; reveal = Files.reveal; set_cover };
    notify;
    clock = (mono_clock :> Eio.Time.Mono.ty Eio.Resource.t);
  }
