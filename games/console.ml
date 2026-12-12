type t = {
  id : string;
  name : string;
  extensions : string list;
  database : string;
  thumbnails : string;
  emulator : string;
  core : string;
}

let all =
  [
    {
      id = "md";
      name = "Mega Drive";
      extensions = [ "md"; "gen"; "bin" ];
      database = "MD";
      thumbnails = "Sega_-_Mega_Drive_-_Genesis";
      emulator = "Genesis Plus GX";
      core = "genesis_plus_gx_libretro";
    };
    {
      id = "sms";
      name = "Master System";
      extensions = [ "sms" ];
      database = "SMS";
      thumbnails = "Sega_-_Master_System_-_Mark_III";
      emulator = "Genesis Plus GX";
      core = "genesis_plus_gx_libretro";
    };
    {
      id = "gg";
      name = "Game Gear";
      extensions = [ "gg" ];
      database = "GG";
      thumbnails = "Sega_-_Game_Gear";
      emulator = "Genesis Plus GX";
      core = "genesis_plus_gx_libretro";
    };
    {
      id = "nes";
      name = "NES";
      extensions = [ "nes" ];
      database = "NES";
      thumbnails = "Nintendo_-_Nintendo_Entertainment_System";
      emulator = "FCEUmm";
      core = "fceumm_libretro";
    };
    {
      id = "n64";
      name = "Nintendo 64";
      extensions = [ "z64"; "n64"; "v64" ];
      database = "N64";
      thumbnails = "Nintendo_-_Nintendo_64";
      emulator = "Mupen64Plus-Next";
      core = "mupen64plus_next_libretro";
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

(* The player's places for a core, as Emulator.cpp has them: the user's, then
   the system's, each the non-packaged one first. *)
let core_folders =
  [
    "/boot/home/config/non-packaged/add-ons/libretro";
    "/boot/home/config/add-ons/libretro";
    "/boot/system/non-packaged/add-ons/libretro";
    "/boot/system/add-ons/libretro";
  ]

let installed c =
  List.exists
    (fun folder -> Sys.file_exists (Filename.concat folder (c.core ^ ".so")))
    core_folders
