module Strings = Map.Make (String)

type entry = {
  name : string;
  title : string;
  developer : string;
  publisher : string;
  genre : string;
  date : string;
  description : string;
}

type t = entry Strings.t

let key ~database ~crc = database ^ "\t" ^ crc

let unescape text =
  let b = Buffer.create (String.length text) in
  let n = String.length text in
  let rec copy i =
    if i < n then
      if i + 1 < n && Char.equal text.[i] '\\' && Char.equal text.[i + 1] 'n'
      then begin
        Buffer.add_char b '\n';
        copy (i + 2)
      end
      else begin
        Buffer.add_char b text.[i];
        copy (i + 1)
      end
  in
  copy 0;
  Buffer.contents b

let of_string text =
  List.fold_left
    (fun games line ->
      match String.split_on_char '\t' line with
      | [
       database;
       crc;
       name;
       title;
       developer;
       publisher;
       genre;
       date;
       description;
      ] ->
          Strings.add (key ~database ~crc)
            {
              name;
              title;
              developer;
              publisher;
              genre;
              date;
              description = unescape description;
            }
            games
      | _ -> games)
    Strings.empty
    (String.split_on_char '\n' text)

let load path =
  match In_channel.with_open_bin path In_channel.input_all with
  | text -> of_string text
  | exception Sys_error _ -> Strings.empty

let find t (console : Console.t) ~crc =
  Strings.find_opt (key ~database:console.database ~crc) t
