(** What OpenVGDB knows of console games, by console and CRC-32: games.tsv,
    which scripts/openvgdb.sh cuts from it, a line a game of nine fields split
    by tabs: console, CRC, name, title, developer, publisher, genre, date and
    description, whose line breaks are written ["\n"]. *)

type t

type entry = {
  name : string;
  title : string;
  developer : string;
  publisher : string;
  genre : string;
  date : string;
  description : string;
}

val of_string : string -> t
(** A line without nine fields is left out. *)

val load : string -> t
(** [load path] reads the file at [path]: none is a database without games. *)

val find : t -> Console.t -> crc:string -> entry option
(** [crc] as {!Game.kind}'s, eight upper-case hexadecimal digits. *)
