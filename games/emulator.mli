(** The emulators Games knows, each a libretro core the player loads and a
    package of its own, which Games' release builds (package/ports) and Games
    installs from Sente's repository. Games shows a console's games whether its
    emulator is installed or not, and plays them once it is. *)

type t = private {
  name : string;  (** As the user reads it: ["Genesis Plus GX"]. *)
  package : string;
      (** Its package, which puts [package ^ ".so"] in [add-ons/libretro], where
          the player looks for it. *)
  credit : string;
      (** Who made it and under what licence, as Games' About and the emulator's
          page say it. *)
}

val genesis_plus_gx : t
val fceumm : t
val mupen64plus_next : t

val all : t list
(** In the order the sidebar's consoles first name them. *)

val equal : t -> t -> bool

val installed : t -> bool
(** [installed emulator] is whether its core is in one of the folders the player
    looks in, however it got there: from a repository, a package file or by
    hand. *)
