(** The native games of Sente's repository: its [games/] folder, a folder a game
    with its details and pictures, which scripts/launchbox.py cuts from
    LaunchBox's database. Read where the repository is, when it is a folder on
    this computer, as on air/OS's image; else fetched from it into Games' cache,
    and read from there when the repository cannot be reached. *)

val base_url : string -> string option
(** [base_url settings] is the repository's URL in pkgman's settings of it, as
    [pkgman add-repo] writes them: its [baseurl=] line. *)

val index_of_string : string -> string list
(** The packages of an index, a line each. *)

val info_of_string : string -> (string * string) list
(** A game's details, a [key<tab>value] line each, whose line breaks are written
    ["\n"]. *)

val read : folder:string -> programs:string -> Game.t list
(** [read ~folder ~programs] is the games of the catalogue in [folder], the
    paths of their programs under [programs]; one whose details name no program
    or signature is left out. *)

val available : Repository.t -> Game.t list -> Game.t list
(** [available repository games] is [games] but the native ones that are neither
    installed nor offered by [repository], when it is enabled: its catalogue may
    tell of a game it has no package of for this computer. While it is disabled,
    every game of its catalogue stays, to be installed once it is enabled again.
*)

val fetch :
  Guitype_web.t ->
  url:string ->
  cache:string ->
  (unit, [> Guitype_web.error ]) result
(** [fetch web ~url ~cache] copies the catalogue of the repository at [url] into
    [cache]: its index and the games' details each time, as they change, and
    their pictures once, as they do not. *)
