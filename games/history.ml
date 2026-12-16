type 'a t = { behind : 'a list; now : 'a; ahead : 'a list }

let make now = { behind = []; now; ahead = [] }
let now t = t.now

let go ~equal next t =
  if equal next t.now then t
  else { behind = t.now :: t.behind; now = next; ahead = [] }

let change f t = { t with now = f t.now }

let back t =
  match t.behind with
  | [] -> None
  | now :: behind -> Some { behind; now; ahead = t.now :: t.ahead }

let forward t =
  match t.ahead with
  | [] -> None
  | now :: ahead -> Some { behind = t.now :: t.behind; now; ahead }

let keep ~equal ~there ~instead t =
  let now = if there t.now then t.now else instead t.now in
  let kept places =
    let _, kept =
      List.fold_left
        (fun (last, kept) place ->
          if there place && not (equal place last) then (place, place :: kept)
          else (last, kept))
        (now, []) places
    in
    List.rev kept
  in
  { behind = kept t.behind; now; ahead = kept t.ahead }
