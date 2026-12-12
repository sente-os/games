(** The consoles Games plays, each with a libretro core in the player: what its
    files are called, and where the database and libretro's thumbnails know its
    games, and which emulator plays them. The player keeps the same table with
    each pad's buttons; a console is added to both, with its core's package,
    which Games releases beside itself (package/ports). *)

type t = private {
  id : string;  (** In the library and the player's arguments: ["md"]. *)
  name : string;  (** As the user reads it: ["Mega Drive"]. *)
  extensions : string list;  (** Its files', lower case, without the dot. *)
  database : string;  (** Its system in OpenVGDB, as games.tsv has it. *)
  thumbnails : string;  (** Its repository at github.com/libretro-thumbnails. *)
  emulator : string;  (** Its libretro core, as the user reads it. *)
  core : string;
      (** Its core's package, which puts [core ^ ".so"] in [add-ons/libretro],
          where the player looks for it. *)
}

val all : t list
(** In the order the sidebar lists them. *)

val of_id : string -> t option

val of_file : string -> t option
(** [of_file path] is the console whose games have [path]'s extension, in any
    case. *)

val equal : t -> t -> bool

val installed : t -> bool
(** [installed console] is whether its core is in one of the folders the player
    looks in. *)
