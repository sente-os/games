(** The console games the user added, kept in a message flattened in
    [~/config/settings/Games/Library], a ["game"] message each, as the C++
    Cartridge kept it. Each game's file is Games', copied into its console's
    folder of [~/config/non-packaged/data/Games/Games], and goes to the Trash
    when it leaves the library. *)

type error = [ `Not_a_game | `Game_file of string ]

val error_to_string : error -> string

val crc : string -> string
(** [crc data] is the CRC-32 of the game in a file of [data], which leaves out
    an NES file's header and reads a Nintendo 64 file in one byte order, as
    eight upper-case hexadecimal digits: the database's key. *)

val identify : Database.t -> string -> (Game.t, [> error ]) result
(** [identify database path] is the game in the file at [path]: its console by
    its extension, its CRC and what [database] knows of it. A file of no
    console's, empty or larger than any console's game is [`Not_a_game]. *)

val adopt : folder:string -> Game.t -> (Game.t, [> error ]) result
(** [adopt ~folder game] is [game] with its file in its console's folder under
    [folder], named as its console's name: copied there unless it is there
    already, under a name of its own ("Sonic 2.md" beside another "Sonic.md"),
    or the copy made before of the same game. A native game is left as it is. *)

val added : Game.t list -> Game.t list -> Game.t list
(** [added library games] is those of [games] that [library] has not, by their
    files, each once: copies of one game under one name are one file once
    adopted. *)

val files : string list -> string list
(** [files paths] is the files among [paths] and in the folders among them,
    eight folders deep: where games added are looked for. *)

val of_message : Guitype_haiku.Message.t -> Game.t list
(** The console games of a library file; one of a console Games does not play is
    left out. *)

val to_message : Game.t list -> Guitype_haiku.Message.t
(** A library file of the console games of a list; native games are the
    catalogue's, and are left out. *)
