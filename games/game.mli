(** A game in the library: a console's, from a file the user added, or a native
    game of Sente's repository, from its catalogue. *)

type run = {
  program : string;  (** Its program's path. *)
  signature : string;  (** Its program's, to find it running. *)
  window : string list;  (** Its program's options to play in a window. *)
  full_screen : string list;  (** And to play in full screen. *)
  data : string option;
      (** The folder of the original game's files it needs, under Games' folder,
          given to its program as its argument. *)
  data_check : string option;  (** A file that folder has, to know it by. *)
  data_help : string option;
      (** How to come by them, in a sentence or two, where its shop gives no
          installer, as Steam gives none. *)
  downloads : Downloads.file list;
      (** Its files, where its makers give them to anyone: fetched into [data]'s
          folder, rather than asked for. *)
}
(** How Games starts a native game: what its package installs beside its
    program, so that it plays with no store. *)

type native = {
  package : string;  (** Installed from Sente's repository by this name. *)
  engine : string option;
      (** Its package's title, where it is not the game's: what plays it. *)
  store : string option;  (** Where the game is sold. *)
  cover : string option;  (** Its pictures' paths, those it has. *)
  background : string option;
  logo : string option;
  screenshots : string option list;
      (** In order: none in the place of one that is not here yet. *)
  run : run option;  (** How to start it, once its package is installed. *)
}

type kind =
  | Console of { console : Console.t; crc : string }
  | Native of native
      (** A console game's [crc] is its file's CRC-32, as the database has it.
      *)

type t = {
  path : string;
      (** A console game's file, or a native game's folder in the catalogue:
          what the library knows it by. *)
  kind : kind;
  name : string;  (** Its No-Intro name, or its file's without extension. *)
  title : string;  (** Empty when the database has none. *)
  developer : string;
  publisher : string;
  genre : string;
  date : string;
      (** As the database writes it: ["1998-09-30"], ["Jul2, 1993"]. *)
  description : string;
}

val title : t -> string
(** Its title, or else its name: what the library shows. *)

val year : t -> string option
(** The last four digits together in its date. *)

val compare_titles : t -> t -> int
(** By title, in any case, as the library sorts them. *)
