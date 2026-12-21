(* The program: Games' window, on this computer. *)

open Guitype
module G = Games
module Haiku = Guitype_haiku
module Browser = Games_screens.Browser
module Computer = Games_screens.Computer
module Logging = Games_screens.Logging

(* The program's file, whose icon it wears: Deskbar starts it by a link in its
   menu, which has none. *)
let program = Unix.realpath Sys.executable_name
let signature = "application/x-vnd.sente-games"

(* What a Mega Drive game has in its header, at byte 256 or, in a few, the
   next: its extension, ".md", is Markdown's too. *)
let game_rule = {|0.8 [256:257] ("SEGA")|}

let system_folder which =
  match Files.folder which with
  | Ok path -> path
  | Error e ->
      prerr_endline (Files.error_to_string e);
      exit 1

let folders () : Computer.folders =
  let in_ folder name = Filename.concat (system_folder folder) name in
  let make path =
    (match Sys.mkdir path 0o755 with () -> () | exception Sys_error _ -> ());
    path
  in
  let settings = make (in_ Settings "Games")
  and data_folder = make (in_ Data "Games") in
  {
    settings;
    games = make (Filename.concat data_folder "Games");
    cache = make (in_ Cache "Games");
    data = in_ System_data "Games";
    programs = in_ System_data "Games";
    installed = make (Filename.concat data_folder "Installed");
  }

(* The details Tracker shows of a game's file, as columns, and finds. *)
let attributes : Haiku.File_type.attribute list =
  let column ?(indexed = false) ?(shown = true) name label
      (kind : Haiku.File_type.kind) width =
    ({ name; label; kind; shown; width; indexed } : Haiku.File_type.attribute)
  in
  [
    column "Game:Title" "Title" String 14. ~indexed:true;
    column "Game:Console" "Console" String 8. ~indexed:true;
    column "Game:Developer" "Developer" String 10.;
    column "Game:Publisher" "Publisher" String 10.;
    column "Game:Genre" "Genre" String 8.;
    column "Game:Released" "Released" String 7.;
    column "Game:Played" "Last played" Time 10. ~indexed:true;
    column "Game:Minutes" "Minutes played" Int32 6.;
    column "Game:Description" "Description" String 20. ~shown:false;
  ]

(* Only a program that runs may install one. *)
let install_file_type () =
  match
    Haiku.File_type.install Browser.game_type ~description:"Game"
      ~long_description:"A game Games plays" ~app:signature ~rule:game_rule
      ~attributes ()
  with
  | Ok () -> ()
  | Error e ->
      Logging.warn (fun m ->
          m "could not install the games' file type: %s"
            (Haiku.error_to_string e))

let () =
  Log.setup ();
  (* Before Games' folders are made, which would say it has them already. *)
  (match
     G.Cartridge.move
       {
         settings = system_folder Settings;
         data = system_folder Data;
         cache = system_folder Cache;
       }
       ~game_type:Browser.game_type
   with
  | Ok () -> ()
  | Error e ->
      Logging.warn (fun m ->
          m "could not take over Cartridge's files: %s"
            (Haiku.error_to_string e)));
  let folders = folders () in
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let library = Browser.load folders in
  let credit (e : G.Emulator.t) =
    Printf.sprintf "%s games are played by %s, %s"
      (G.Console.names (G.Console.of_emulator e))
      e.name e.credit
  in
  let about =
    {
      App.name = "Games";
      version = Version.number;
      description =
        String.concat "\n\n"
          ("Your console and PC games, played from their covers."
          :: List.map credit G.Emulator.all);
      maker = "Sente";
      since = 2026;
    }
  in
  let mono_clock = Eio.Stdenv.mono_clock env in
  let web =
    Guitype_web.create ~sw ~net:(Eio.Stdenv.net env) ~mono_clock ~about
  in
  let computer =
    Computer.this ~fs:(Eio.Stdenv.fs env) ~mono_clock ~web folders
  in
  App.main ~id:signature ~about (fun () ->
      install_file_type ();
      Browser.make computer ~program ~library ())
