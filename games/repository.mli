(** Sente's package repository as this computer has it, which decides what Games
    can install: a native game or an emulator not installed comes from it, and
    from no other repository, as one of the same name elsewhere is not the one
    Games knows. *)

type t =
  | Disabled
      (** Not among the system's repositories: what is not installed is shown,
          and cannot be installed. *)
  | Enabled of string list
      (** Among them, with the packages it offers, as its cache has them. *)

val name : string
(** Its name, as its [repo.info] and pkgman's settings give it: ["Sente"]. *)

val offers : t -> string -> bool
(** [offers repository package] is whether [package] can be installed from it.
*)
