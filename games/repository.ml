type t = Disabled | Enabled of string list

let name = "Sente"

let offers repository package =
  match repository with
  | Disabled -> false
  | Enabled packages -> List.mem package packages
