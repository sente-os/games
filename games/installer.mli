(** A PC game's installer for Windows, as GOG gives a game to whoever bought it:
    its files are taken out by innoextract, a package of Sente's repository, and
    nothing of it is run. *)

val package : string
(** The package that unpacks them, installed as the first is chosen. *)

val command : unit -> string option
(** Its program, where it is installed, whichever way it came. *)

val is_installer : string -> bool
(** [is_installer path] is whether a file so named may be one: an [.exe]. *)

type error =
  | Missing_part of string
      (** A large installer is in parts, and this one, by its name, is not
          beside it. *)
  | Not_an_installer  (** Or of a kind innoextract does not know. *)
  | Another_game  (** It holds no file of that name. *)
  | Failed of string  (** What innoextract or the system said. *)

val error_to_string : error -> string

val unpack :
  command:string ->
  pause:(unit -> unit) ->
  check:string ->
  into:string ->
  string ->
  (unit, error) result
(** [unpack ~command ~pause ~check ~into installer] puts in [into] the folder of
    the installer's files that has one named [check], in any case. It calls
    [pause] again and again while innoextract works, and stops it if [pause] is
    cancelled. Where the installer asks for a language, the game is in English.
    [into] is as it was unless it is [Ok]. *)

val copy_folder : from:string -> into:string -> (unit, string) result
(** [copy_folder ~from ~into] puts in [into] the files of the folder a game is
    installed in, for who has no installer. [into] is as it was unless they were
    all copied. *)
