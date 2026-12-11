(** How the user set each game to be played, kept in a message flattened in
    [~/config/settings/Games/Game settings]: a ["game"] message each. A native
    game is known by its package, wherever its catalogue is read from; a console
    game by its file in Games' folder. *)

type display =
  | Window  (** As every game plays until it is set otherwise. *)
  | Full_screen

type t

val empty : t

val display : t -> Game.t -> display
(** Its display, [Window] unless the user set another. *)

val set : t -> Game.t -> display -> t

val options : Game.t -> display -> string list
(** What its program is given to play in [display]: a native game's own options,
    as its catalogue names them, which go before its files' folder; the player's
    [--full-screen], which goes after the game's file. Each is given in a window
    too where the game names one, as an engine may keep its own full screen from
    the last time. *)

val of_message : Guitype.Haiku.Message.t -> t
val to_message : t -> Guitype.Haiku.Message.t
