(** The player each console game is played in: Games' player program, copied
    under the game's title with a signature of its own, as Deskbar names a
    process by its file and shows the processes of one signature as one entry.
*)

val signature : string -> string
(** [signature path] is the player's signature for the game at [path]: the same
    for a game each time, and another for each game. *)

val copy :
  player:string ->
  folder:string ->
  name:string ->
  signature:string ->
  (string, [> Guitype.Haiku.error ]) result
(** [copy ~player ~folder ~name ~signature] is the path of a copy of the program
    [player] named [name] with [signature], in a folder of its own under
    [folder]: made when missing, and again when [player] has changed. *)
