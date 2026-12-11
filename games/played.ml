(* From an hour and a half, as Steam does, hours say more than minutes. *)
let minutes_in_hours = 90

let text ~date ~last ~minutes =
  match last with
  | None -> ""
  | Some last ->
      let played =
        if minutes >= minutes_in_hours then
          Printf.sprintf ", %.1f hours played" (Float.of_int minutes /. 60.)
        else if minutes > 1 then Printf.sprintf ", %d minutes played" minutes
        else ""
      in
      "Last played " ^ date last ^ played
