(** What a console game's page says of how it was played, from what the player
    writes on its file. *)

val text :
  date:(Ptime.t -> string) -> last:Ptime.t option -> minutes:int -> string
(** ["Last played <date>, 12 minutes played"], or hours from an hour and a half
    on; nothing for a game never played. [date] writes the day. *)
