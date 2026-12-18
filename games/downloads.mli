(** The files of a game whose makers give them to anyone, as Xonotic's are,
    fetched from where they publish them: pieces of their own archive, each
    checked. *)

type file = {
  path : string;  (** Under the game's folder. *)
  url : string;  (** The archive it is a piece of. *)
  offset : int;  (** Where in the archive it begins. *)
  size : int;  (** How many bytes of the archive it is. *)
  digest : string;  (** Its BLAKE2b-256, in hexadecimal. *)
  inflated : int option;
      (** How long it is, when the archive holds it deflated. *)
}

val file_of_string : string -> file option
(** As a game's [info] writes one, with spaces between:
    [path url offset size digest], and then [inflated] if it is. A path that
    leaves the folder is none. *)

val total : file list -> int
(** The bytes fetched for them all. *)

val missing : folder:string -> file list -> file list
(** Those not in the folder: a file is there only whole and checked. *)

type get =
  url:string ->
  offset:int ->
  length:int ->
  (string -> unit) ->
  (unit, [ `Lost of string | `Refused of string ]) result
(** Gives so many bytes of the address, as they come: [`Lost] when asking again
    may do better, and [`Refused] when not. *)

val web : Guitype_web.t -> get

type error = [ `Files of string ]

val error_to_string : error -> string

val fetch :
  get:get ->
  pause:(unit -> unit) ->
  folder:string ->
  on_progress:(int -> unit) ->
  file list ->
  (unit, [> error ]) result
(** Fetches those {!missing}, one by one, and says how many bytes of {!total}
    are there. What came of a file before it was stopped, or the connection
    lost, is kept beside it and gone on from, here after a [pause] and in a
    later call alike. It gives up once five tries in a row bring nothing. *)
