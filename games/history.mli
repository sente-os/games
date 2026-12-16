(** Where a window has been, gone through with Back and Forward. *)

type 'a t

val make : 'a -> 'a t
val now : 'a t -> 'a

val go : equal:('a -> 'a -> bool) -> 'a -> 'a t -> 'a t
(** To another place, with nothing ahead any more; nothing changes if it is
    where the window is. *)

val change : ('a -> 'a) -> 'a t -> 'a t
(** The place the window is at, changed where it is: no step back leads to what
    it was. *)

val back : 'a t -> 'a t option
(** [None] if nothing is behind. *)

val forward : 'a t -> 'a t option
(** [None] if nothing is ahead. *)

val keep :
  equal:('a -> 'a -> bool) ->
  there:('a -> bool) ->
  instead:('a -> 'a) ->
  'a t ->
  'a t
(** Without the places that are no longer [there], as the page of a game that
    was uninstalled: the window goes from such a place to what is there
    [instead], and no step back or forward leads to one, or to where the window
    already is. *)
