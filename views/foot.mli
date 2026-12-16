(** A window's foot, there while something goes on: under the window's page,
    which is the shorter for it but does not move, whichever it is. *)

type going_on = {
  doing : string;
  part : float option;  (** How much of it is done, 0 to 1, for a bar. *)
}

val make :
  going_on:going_on option Guitype.Reactive.accessor -> unit -> Guitype.View.t
(** Its text begins where a page's does, and its bar ends where a page's parts
    do. *)
