(** The consoles Games plays, each with a libretro core in the player: what its
    files are called, and where the database and libretro's thumbnails know its
    games, and which emulator plays them. The player keeps the same table with
    each pad's buttons; a console is added to both, with its emulator. *)

type t = private {
  id : string;  (** In the library and the player's arguments: ["md"]. *)
  name : string;  (** As the user reads it: ["Mega Drive"]. *)
  extensions : string list;  (** Its files', lower case, without the dot. *)
  database : string;  (** Its system in OpenVGDB, as games.tsv has it. *)
  thumbnails : string;  (** Its repository at github.com/libretro-thumbnails. *)
  emulator : Emulator.t;  (** What plays its games. *)
}

val all : t list
(** In the order the sidebar lists them. *)

val of_id : string -> t option

val of_ids : string -> t list
(** [of_ids text] is the consoles whose ids are in [text], a space between each,
    in the order of {!all}; an id of no console's is left out. *)

val to_ids : t list -> string
(** What {!of_ids} reads, as a setting keeps it. *)

val of_file : string -> t option
(** [of_file path] is the console whose games have [path]'s extension, in any
    case. *)

val equal : t -> t -> bool

val names : t list -> string
(** [names consoles] is their names as a sentence lists them:
    ["Mega Drive, Master System and Game Gear"]. *)

val of_emulator : Emulator.t -> t list
(** [of_emulator emulator] is the consoles whose games [emulator] plays, in the
    order of {!all}. *)
