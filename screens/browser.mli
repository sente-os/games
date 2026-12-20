(** Games' window, with its settings and its repositories: the person's console
    games, played by the player in a process of their own, and the native games
    of Sente's repository, each installed from its page. *)

val game_type : string
(** The type of a game's file. *)

type library = {
  games : Games.Game.t list;
  moved : bool;
      (** Whether a game's file was copied into Games' folder since the library
          was kept, which is then kept again. *)
}

val load : Computer.folders -> library
(** The library as it was kept, each game in Games' folder and with its details
    on its file. *)

val make : Computer.t -> program:string -> library:library -> unit -> unit
(** Opens the window on the computer. [program] is the program's file, whose
    icon it wears. What can be installed and what is, is read at once, then
    again as it changes; a file opened is added to the library and played. *)
