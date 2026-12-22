module Message = Guitype_haiku.Message

type display = Window | Full_screen

module Keys = Map.Make (String)

type t = display Keys.t

let empty = Keys.empty

(* A package's name has no slash and a file's path starts with one, so the
   two kinds never share a key. *)
let key (g : Game.t) =
  match g.kind with Native n -> n.package | Console _ -> g.path

let display t g = Option.value (Keys.find_opt (key g) t) ~default:Window

let set t g = function
  | Window -> Keys.remove (key g) t
  | Full_screen -> Keys.add (key g) Full_screen t

let options (g : Game.t) display =
  match (g.kind, display) with
  | Native { run = Some r; _ }, Window -> r.window
  | Native { run = Some r; _ }, Full_screen -> r.full_screen
  | Native { run = None; _ }, (Window | Full_screen) -> []
  | Console _, Window -> []
  | Console _, Full_screen -> [ "--full-screen" ]

let string name game =
  match Message.find name game with
  | String s :: _ -> Some s
  | (Int32 _ | Int64 _ | Bool _ | Float _ | Rect _ | Message _) :: _ | [] ->
      None

let full_screen game =
  match Message.find "full screen" game with
  | Bool b :: _ -> b
  | (String _ | Int32 _ | Int64 _ | Float _ | Rect _ | Message _) :: _ | [] ->
      false

let of_message (m : Message.t) =
  List.fold_left
    (fun t (value : Message.value) ->
      match value with
      | Message game -> (
          match string "key" game with
          | Some key when full_screen game -> Keys.add key Full_screen t
          | Some _ | None -> t)
      | String _ | Int32 _ | Int64 _ | Bool _ | Float _ | Rect _ -> t)
    empty (Message.find "game" m)

let to_message t : Message.t =
  List.map
    (fun (key, display) ->
      ( "game",
        Message.Message
          [
            ("key", String key);
            ( "full screen",
              Bool (match display with Window -> false | Full_screen -> true) );
          ] ))
    (Keys.bindings t)
