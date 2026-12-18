type t = {
  id : string;
  name : string;
  extensions : string list;
  database : string;
  thumbnails : string;
  emulator : Emulator.t;
}

let all =
  [
    {
      id = "md";
      name = "Mega Drive";
      extensions = [ "md"; "gen"; "bin" ];
      database = "MD";
      thumbnails = "Sega_-_Mega_Drive_-_Genesis";
      emulator = Emulator.genesis_plus_gx;
    };
    {
      id = "sms";
      name = "Master System";
      extensions = [ "sms" ];
      database = "SMS";
      thumbnails = "Sega_-_Master_System_-_Mark_III";
      emulator = Emulator.genesis_plus_gx;
    };
    {
      id = "gg";
      name = "Game Gear";
      extensions = [ "gg" ];
      database = "GG";
      thumbnails = "Sega_-_Game_Gear";
      emulator = Emulator.genesis_plus_gx;
    };
    {
      id = "nes";
      name = "NES";
      extensions = [ "nes" ];
      database = "NES";
      thumbnails = "Nintendo_-_Nintendo_Entertainment_System";
      emulator = Emulator.fceumm;
    };
    {
      id = "n64";
      name = "Nintendo 64";
      extensions = [ "z64"; "n64"; "v64" ];
      database = "N64";
      thumbnails = "Nintendo_-_Nintendo_64";
      emulator = Emulator.mupen64plus_next;
    };
  ]

let equal a b = String.equal a.id b.id
let of_id id = List.find_opt (fun c -> String.equal c.id id) all

let of_ids text =
  let ids = String.split_on_char ' ' text in
  List.filter (fun c -> List.mem c.id ids) all

let to_ids consoles = String.concat " " (List.map (fun c -> c.id) consoles)

let of_file path =
  match Filename.extension path with
  | "" -> None
  | dotted ->
      let extension =
        String.lowercase_ascii (String.sub dotted 1 (String.length dotted - 1))
      in
      List.find_opt (fun c -> List.mem extension c.extensions) all

let of_emulator e = List.filter (fun c -> Emulator.equal c.emulator e) all

let names consoles =
  match List.rev_map (fun c -> c.name) consoles with
  | [] -> ""
  | last :: [] -> last
  | last :: others -> String.concat ", " (List.rev others) ^ " and " ^ last
