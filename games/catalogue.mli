(** The native games of Sente's repository: its [games/] folder, a folder a game
    with its page, the file the registry keeps of its package, [<package>.toml],
    and the pictures its [[game]] names. Read where the repository is, when it
    is a folder on this computer, as on air/OS's image; else fetched from it
    into Games' cache, and read from there when the repository cannot be
    reached. How a game is started is not its page's but its package's: the run
    file it installs, [games/<package>.toml] in Games' folder of programs. *)

val base_url : string -> string option
(** [base_url settings] is the repository's URL in pkgman's settings of it, as
    [pkgman add-repo] writes them: its [baseurl=] line. *)

val index_of_string : string -> string list
(** The packages of an index, a line each. *)

val read : folder:string -> programs:string -> Game.t list
(** [read ~folder ~programs] is the games of the catalogue in [folder], each
    with how to start it where its package is installed under [programs], and
    those installed there the catalogue does not have, known by their package. A
    page or a run file that is not what it should be is as none; a game with
    neither is left out. *)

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
    [cache]: its index and the games' pages each time, as they change, and their
    pictures once, as each is named by its content: one a page no longer names
    goes. *)
