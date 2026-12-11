type t = {
  id : string;
  name : string;
  extensions : string list;
  database : string;
  thumbnails : string;
}

let all =
  [
    {
      id = "md";
      name = "Mega Drive";
      extensions = [ "md"; "gen"; "bin" ];
      database = "MD";
      thumbnails = "Sega_-_Mega_Drive_-_Genesis";
    };
    {
      id = "sms";
      name = "Master System";
      extensions = [ "sms" ];
      database = "SMS";
      thumbnails = "Sega_-_Master_System_-_Mark_III";
    };
    {
      id = "gg";
      name = "Game Gear";
      extensions = [ "gg" ];
      database = "GG";
      thumbnails = "Sega_-_Game_Gear";
    };
    {
      id = "nes";
      name = "NES";
      extensions = [ "nes" ];
      database = "NES";
      thumbnails = "Nintendo_-_Nintendo_Entertainment_System";
    };
    {
      id = "n64";
      name = "Nintendo 64";
      extensions = [ "z64"; "n64"; "v64" ];
      database = "N64";
      thumbnails = "Nintendo_-_Nintendo_64";
    };
  ]

let equal a b = String.equal a.id b.id
let of_id id = List.find_opt (fun c -> String.equal c.id id) all

let of_file path =
  match Filename.extension path with
  | "" -> None
  | dotted ->
      let extension =
        String.lowercase_ascii (String.sub dotted 1 (String.length dotted - 1))
      in
      List.find_opt (fun c -> List.mem extension c.extensions) all
