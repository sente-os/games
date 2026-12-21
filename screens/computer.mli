(** The computer Games runs on: all its window reads of it and does to it, so
    that the window can be tested with another. *)

module P := Guitype_haiku.Package_kit

type folders = {
  settings : string;  (** ~/config/settings/Games: the library. *)
  games : string;  (** Its games' files, a folder a console or native game. *)
  cache : string;  (** Covers, the catalogue fetched, the players' copies. *)
  data : string;  (** What its package installs: the player, the database. *)
  programs : string;
      (** Where the native games' packages put their programs. *)
  installed : string;
      (** A file for each native game installed, of the type and with the
          attributes of a game's file, which queries find and opening plays. *)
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
      (** The name and the URL of each repository the person has had, enabled or
          not, as Haiku's own Repositories preferences keep them, in its file: a
          repository disabled in one is there to be enabled in the other. *)
  keep_known : (string * string) list -> (unit, string) result;
  has_emulator : Games.Emulator.t -> bool;  (** {!Games.Emulator.installed}. *)
  unpacker : unit -> string option;  (** {!Games.Installer.command}. *)
  changed : unit -> (string * float) list;
      (** When each folder of packages, and the system's copy of each
          repository, last changed, by name: another answer says that something
          was installed, uninstalled or done to a repository, by anyone. *)
}

type web = {
  catalogue : url:string -> cache:string -> (unit, Guitype_web.error) result;
      (** {!Games.Catalogue.fetch}. *)
  picture : url:string -> string -> (unit, Guitype_web.error) result;
      (** {!Games.Thumbnail.fetch}. *)
  piece : Games.Downloads.get;
}

type programs = {
  activate : string -> bool;
  start :
    arguments:string list -> string -> (unit, Guitype.Program.error) result;
  send :
    string ->
    name:string ->
    Guitype.Message.t ->
    (unit, Guitype.Program.delivery) result;
  player :
    name:string -> signature:string -> (string, Guitype_haiku.error) result;
      (** {!Games.Player.copy}, of the player installed. *)
  open_url : string -> (unit, Guitype.Program.error) result;
}
(** {!Guitype.Program}, for what Games starts. *)

type files = {
  trash : string -> (unit, Guitype.Files.error) result;
  reveal : string -> (unit, Guitype.Files.error) result;
  set_cover : string -> picture:string -> unit;
      (** A game's cover as its file's thumbnail, so Tracker and Spotty show the
          file as Games shows the game; written once, as it holds until the file
          changes. *)
}

type t = {
  folders : folders;
  packages : packages;
  web : web;
  programs : programs;
  files : files;
  notify : id:string -> string -> unit;
      (** Tells the person, in place of what was told with the same [id]. *)
  clock : Eio.Time.Mono.ty Eio.Resource.t;
}

val player : folders -> string
(** The player's program. *)

val this :
  fs:_ Eio.Path.t ->
  mono_clock:_ Eio.Time.Mono.t ->
  web:Guitype_web.t ->
  folders ->
  t
(** The one it runs on. *)
