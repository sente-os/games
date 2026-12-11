(** Cartridge's files, which Games takes over once: Games is what Cartridge
    became when its library was rewritten, and keeps what the user had in
    folders of its own name. *)

type folders = {
  settings : string;  (** [~/config/settings] *)
  data : string;  (** [~/config/non-packaged/data] *)
  cache : string;  (** [~/config/cache] *)
}

val move :
  folders -> game_type:string -> (unit, [> Guitype.Haiku.error ]) result
(** [move folders ~game_type] moves Cartridge's settings, data and cache folders
    to Games' when Games has none yet, so it happens once: the games, their
    saves and the Controls window's keys with them. The library then names the
    games where they now are, the library window's frame becomes Games' main
    window's, each game's file takes [game_type], and the cache's copies of
    Cartridge's player, named for Cartridge, go. *)
