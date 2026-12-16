(** A console game's pictures, from libretro's thumbnails on GitHub, kept in
    Games' cache: fetched once, then read from there. *)

type kind =
  | Boxart
  | Snap
  | Title  (** Its box, a moment of play, its title screen. *)

val url : Console.t -> kind -> name:string -> string
(** [url console kind ~name] is where libretro keeps the picture of the game
    named [name], its No-Intro name. *)

val file : cache:string -> Console.t -> kind -> name:string -> string
(** [file ~cache console kind ~name] is where it is kept under [cache]. *)

val fetch :
  Guitype_web.t -> url:string -> string -> (unit, [> Guitype_web.error ]) result
(** [fetch web ~url file] fetches the picture into [file] unless it is there:
    one libretro has none of is kept as an empty file, so it is not asked for
    again. *)

val picture : string -> string option
(** [picture file] is [file] when it holds a picture fetched. *)
