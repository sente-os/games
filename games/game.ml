type native = {
  package : string;
  program : string;
  signature : string;
  data : string option;
  data_check : string option;
  data_help : string option;
  gog : string option;
  downloads : Downloads.file list;
  pictures : string list;
  window : string list;
  full_screen : string list;
}

type kind =
  | Console of { console : Console.t; crc : string }
  | Native of native

type t = {
  path : string;
  kind : kind;
  name : string;
  title : string;
  developer : string;
  publisher : string;
  genre : string;
  date : string;
  description : string;
}

let title t = match t.title with "" -> t.name | title -> title

let year t =
  let digit i = match t.date.[i] with '0' .. '9' -> true | _ -> false in
  let rec from i =
    if i < 0 then None
    else if digit i && digit (i + 1) && digit (i + 2) && digit (i + 3) then
      Some (String.sub t.date i 4)
    else from (i - 1)
  in
  from (String.length t.date - 4)

let compare_titles a b =
  String.compare
    (String.lowercase_ascii (title a))
    (String.lowercase_ascii (title b))
