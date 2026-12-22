module G = Games
module Message = Guitype_haiku.Message

let strings = Alcotest.(list string)
let opt_string = Alcotest.(option string)

let write path text =
  Out_channel.with_open_bin path (fun oc -> Out_channel.output_string oc text)

let folder () = Filename.temp_dir "games" ""

let console id =
  match G.Console.of_id id with
  | Some c -> c
  | None -> Alcotest.failf "no console %s" id

let consoles () =
  let id path =
    Option.map (fun (c : G.Console.t) -> c.id) (G.Console.of_file path)
  in
  Alcotest.check opt_string "by extension" (Some "md") (id "/a/Sonic.md");
  Alcotest.check opt_string "in any case" (Some "gg") (id "Columns.GG");
  Alcotest.check opt_string "a .bin is the Mega Drive's" (Some "md")
    (id "x.bin");
  Alcotest.check opt_string "the NES's" (Some "nes") (id "Contra.nes");
  List.iter
    (fun file ->
      Alcotest.check opt_string "the Nintendo 64's" (Some "n64") (id file))
    [ "Mario.z64"; "Mario.n64"; "Mario.v64" ];
  Alcotest.check opt_string "no console's" None (id "notes.txt");
  Alcotest.check opt_string "no extension" None (id "README")

let lines path = In_channel.with_open_bin path In_channel.input_lines

(* The player loads a core by name as a game starts, and Games installs it by
   its package, so nothing else would miss one until then: each it loads is a
   console's. *)
let emulators () =
  let suffix = ".so" in
  let cores =
    List.concat_map (String.split_on_char '"')
      (lines "../package/src/Systems.cpp")
    |> List.filter (String.ends_with ~suffix)
    |> List.map Filename.remove_extension
  in
  let consoles =
    List.sort_uniq String.compare
      (List.map (fun (c : G.Console.t) -> c.emulator.package) G.Console.all)
  in
  Alcotest.check strings "the player's, the consoles'" consoles
    (List.sort_uniq String.compare cores)

let game ?(date = "") ?(title = "") name : G.Game.t =
  {
    path = "/" ^ name;
    kind = Console { console = console "md"; crc = "0" };
    name;
    title;
    developer = "";
    publisher = "";
    genre = "";
    date;
    description = "";
  }

let years () =
  let year date = G.Game.year (game ~date "x") in
  Alcotest.check opt_string "an ISO date" (Some "1998") (year "1998-09-30");
  Alcotest.check opt_string "OpenVGDB's" (Some "1993") (year "Jul2, 1993");
  Alcotest.check opt_string "none" None (year "");
  Alcotest.check opt_string "too short" None (year "199");
  Alcotest.check Alcotest.string "the title, or else the name" "Sonic"
    (G.Game.title (game "Sonic (USA)" ~title:"Sonic"));
  Alcotest.check Alcotest.string "the name" "Sonic (USA)"
    (G.Game.title (game "Sonic (USA)"))

let database_text =
  "MD\t12345678\tSonic (USA)\tSonic\tSega\tSega\tPlatform\t1991\tA \
   hedgehog.\\nFast.\n\
   MD\tbad line\n\
   GG\tABCDEF01\tColumns (World)\tColumns\tSega\tSega\tPuzzle\t1990\t\n"

let database () =
  let d = G.Database.of_string database_text in
  let title crc c =
    Option.map
      (fun (e : G.Database.entry) -> e.title)
      (G.Database.find d (console c) ~crc)
  in
  Alcotest.check opt_string "found" (Some "Sonic") (title "12345678" "md");
  Alcotest.check opt_string "by its console" None (title "12345678" "gg");
  Alcotest.check opt_string "another console's" (Some "Columns")
    (title "ABCDEF01" "gg");
  Alcotest.check opt_string "line breaks" (Some "A hedgehog.\nFast.")
    (Option.map
       (fun (e : G.Database.entry) -> e.description)
       (G.Database.find d (console "md") ~crc:"12345678"));
  Alcotest.check opt_string "a missing file" None
    (Option.map
       (fun (e : G.Database.entry) -> e.title)
       (G.Database.find
          (G.Database.load "/nonexistent/games.tsv")
          (console "md") ~crc:"12345678"))

let crc () =
  Alcotest.check Alcotest.string "the check value" "CBF43926"
    (G.Library.crc "123456789");
  Alcotest.check Alcotest.string "nothing" "00000000" (G.Library.crc "");
  Alcotest.check Alcotest.string "an NES game's, without its header" "CBF43926"
    (G.Library.crc ("NES\x1a" ^ String.make 12 '\x01' ^ "123456789"));
  Alcotest.check Alcotest.string "a header and no game" "00000000"
    (G.Library.crc ("NES\x1a" ^ String.make 12 '\x01'));
  let swapped = G.Library.crc "\x37\x80\x40\x12badcfe" in
  Alcotest.check Alcotest.string "a Nintendo 64 game's, in any byte order"
    swapped
    (G.Library.crc "\x80\x37\x12\x40abcdef");
  Alcotest.check Alcotest.string "in words of four bytes"
    (G.Library.crc "\x80\x37\x12\x40abcd")
    (G.Library.crc "\x40\x12\x37\x80dcba");
  Alcotest.check Alcotest.string "an odd byte at its end"
    (G.Library.crc "\x37\x80\x40\x12x")
    (G.Library.crc "\x80\x37\x12\x40x")

let identified = function
  | Ok (g : G.Game.t) -> g
  | Error e -> Alcotest.failf "not identified: %s" (G.Library.error_to_string e)

let identify () =
  let dir = folder () in
  let sonic = Filename.concat dir "sonic.md" in
  write sonic "123456789";
  let d =
    G.Database.of_string
      "MD\tCBF43926\tSonic (USA)\tSonic\tSega\tSega\tPlatform\t1991\t\n"
  in
  let g = identified (G.Library.identify d sonic) in
  Alcotest.check Alcotest.string "known: its name" "Sonic (USA)" g.name;
  Alcotest.check Alcotest.string "its title" "Sonic" g.title;
  let unknown = Filename.concat dir "homebrew.gen" in
  write unknown "abc";
  let g = identified (G.Library.identify d unknown) in
  Alcotest.check Alcotest.string "unknown: its file's name" "homebrew" g.name;
  let not_a_game path =
    match G.Library.identify d path with
    | Error `Not_a_game -> ()
    | Error (`Game_file m) -> Alcotest.failf "unreadable, not refused: %s" m
    | Ok _ -> Alcotest.failf "%s taken for a game" path
  in
  let empty = Filename.concat dir "empty.sms" in
  write empty "";
  let text = Filename.concat dir "notes.txt" in
  write text "hello";
  not_a_game empty;
  not_a_game text;
  not_a_game (Filename.concat dir "missing.md")

let adopt () =
  let dir = folder () in
  let library = Filename.concat dir "Games" in
  let d = G.Database.of_string "" in
  let adopted path =
    match
      G.Library.adopt ~folder:library (identified (G.Library.identify d path))
    with
    | Ok g -> g.path
    | Error e -> Alcotest.failf "not adopted: %s" (G.Library.error_to_string e)
  in
  let first = Filename.concat dir "a.md" in
  write first "one";
  let into = Filename.concat library "Mega Drive" in
  Alcotest.check Alcotest.string "copied into its console's folder"
    (Filename.concat into "a.md")
    (adopted first);
  Alcotest.check Alcotest.string "the same game again: the copy made"
    (Filename.concat into "a.md")
    (adopted first);
  let other = Filename.concat (folder ()) "a.md" in
  write other "two";
  Alcotest.check Alcotest.string "another game of that name: a name of its own"
    (Filename.concat into "a 2.md")
    (adopted other);
  Alcotest.check Alcotest.string "a game already there stays"
    (Filename.concat into "a 2.md")
    (adopted (Filename.concat into "a 2.md"));
  Alcotest.check Alcotest.bool "the file it was copied from stays" true
    (Sys.file_exists first)

let files () =
  let dir = folder () in
  let sub = Filename.concat dir "sub" in
  Sys.mkdir sub 0o755;
  write (Filename.concat dir "b.md") "";
  write (Filename.concat sub "a.gg") "";
  Alcotest.check strings "a folder's files, in its folders too"
    [ Filename.concat dir "b.md"; Filename.concat sub "a.gg" ]
    (G.Library.files [ dir ]);
  Alcotest.check strings "a file"
    [ Filename.concat dir "b.md" ]
    (G.Library.files [ Filename.concat dir "b.md" ]);
  Alcotest.check strings "nothing there" []
    (G.Library.files [ Filename.concat dir "none" ])

let messages () =
  let games =
    [ game "Sonic (USA)" ~title:"Sonic" ~date:"1991"; game "Columns" ]
  in
  let back = G.Library.of_message (G.Library.to_message games) in
  Alcotest.check strings "names"
    [ "Sonic (USA)"; "Columns" ]
    (List.map (fun (g : G.Game.t) -> g.name) back);
  Alcotest.check strings "dates" [ "1991"; "" ]
    (List.map (fun (g : G.Game.t) -> g.date) back);
  let unknown : Message.t =
    [
      ( "game",
        Message [ ("path", String "/x.saturn"); ("system", String "saturn") ] );
      ("frame", Rect (0., 0., 1., 1.));
    ]
  in
  Alcotest.check Alcotest.int "a console Games does not play" 0
    (List.length (G.Library.of_message unknown))

module D = G.Downloads

let file ?inflated ~offset ~archive path content =
  {
    D.path;
    url = "https://example.org/all.zip";
    offset;
    size = String.length archive;
    digest = Digest.BLAKE256.(to_hex (string content));
    inflated;
  }

let downloads_read () =
  let read text = Result.is_ok (Wiretype.Toml.decode D.file_shape text) in
  let is what expected ?(more = "") path =
    Alcotest.(check bool)
      what expected
      (read
         (Printf.sprintf
            "path = %S\n\
             url = \"https://example.org/all.zip\"\n\
             offset = 10\n\
             size = 20\n\
             digest = \"abc\"\n\
             %s"
            path more))
  in
  is "a piece" true "data/a.pk3";
  is "one deflated" true "a" ~more:"inflated = 40\n";
  is "out of the folder" false "../a";
  is "from the root" false "/a";
  is "no size" false "a" ~more:"size = 0\n";
  Alcotest.(check bool) "too little" false (read "path = \"a\"\n")

(* An archive that loses the connection after so many bytes of each ask, and
   tells what it was asked for. *)
let archive ?(most = max_int) text asked ~url:_ ~offset ~length write =
  asked := (offset, length) :: !asked;
  write (String.sub text offset (Int.min most length));
  if most < length then Error (`Lost "gone") else Ok ()

let fetch ?(folder = folder ()) get files =
  let last = ref 0 in
  let ended =
    Eio_main.run (fun _ ->
        D.fetch ~get ~pause:ignore ~folder
          ~on_progress:(fun bytes -> last := bytes)
          files)
  in
  (ended, !last, List.length (D.missing ~folder files))

let ended = Alcotest.(result unit string)
let said (ended, _, _) = Result.map_error D.error_to_string ended
let read path = In_channel.with_open_bin path In_channel.input_all

(* "aaaaaaaaaa", deflated. *)
let deflated = "\x4b\x4c\x84\x01\x00"

let downloads () =
  let text = "..HELLO" ^ deflated ^ "WORLD" in
  let files =
    [
      file "a" "HELLO" ~offset:2 ~archive:"HELLO";
      file "data/b" "aaaaaaaaaa" ~offset:7 ~archive:deflated ~inflated:10;
      file "data/c" "WORLD" ~offset:12 ~archive:"WORLD";
    ]
  in
  let folder = folder () and asked = ref [] in
  let ((_, last, missing) as got) = fetch ~folder (archive text asked) files in
  Alcotest.check ended "all there" (Ok ()) (said got);
  Alcotest.(check int) "none missing" 0 missing;
  Alcotest.(check int) "told to the end" (D.total files) last;
  Alcotest.(check string)
    "one deflated" "aaaaaaaaaa"
    (read (Filename.concat folder "data/b"));
  Alcotest.(check string)
    "one as it is" "WORLD"
    (read (Filename.concat folder "data/c"));
  asked := [];
  ignore (fetch ~folder (archive text asked) files : _ * int * int);
  Alcotest.(check int) "nothing asked for twice" 0 (List.length !asked)

let downloads_go_on () =
  let files = [ file "a" "HELLO" ~offset:2 ~archive:"HELLO" ] in
  let asked = ref [] in
  Alcotest.check ended "past a lost connection" (Ok ())
    (said (fetch (archive ~most:2 "..HELLO" asked) files));
  Alcotest.(check (list (pair int int)))
    "each time from where it was"
    [ (2, 5); (4, 3); (6, 1) ]
    (List.rev !asked);
  let folder = folder () in
  write (Filename.concat folder "a.part") "HEL";
  asked := [];
  Alcotest.check ended "and from another time" (Ok ())
    (said (fetch ~folder (archive "..HELLO" asked) files));
  Alcotest.(check (list (pair int int))) "the rest alone" [ (5, 2) ] !asked

let downloads_fail () =
  let files = [ file "a" "HELLO" ~offset:2 ~archive:"HELLO" ] in
  let asked = ref [] in
  let folder = folder () in
  let ((_, _, missing) as got) =
    fetch ~folder (archive "..HELLA" asked) files
  in
  Alcotest.check ended "one changed" (Error "a came damaged") (said got);
  Alcotest.(check int) "is not there" 1 missing;
  Alcotest.(check bool)
    "nor kept" false
    (Sys.file_exists (Filename.concat folder "a.part"));
  asked := [];
  Alcotest.check ended "nothing comes" (Error "gone")
    (said (fetch (archive ~most:0 "..HELLO" asked) files));
  Alcotest.(check int) "five tries" 5 (List.length !asked);
  let tries = ref 0 in
  let refuse ~url:_ ~offset:_ ~length:_ _ =
    incr tries;
    Error (`Refused "the server answered 404")
  in
  Alcotest.check ended "refused" (Error "the server answered 404")
    (said (fetch refuse files));
  Alcotest.(check int) "once" 1 !tries

let catalogue () =
  Alcotest.check opt_string "pkgman's settings"
    (Some "https://example.org/arm64")
    (G.Catalogue.base_url
       "name=Sente\nbaseurl=https://example.org/arm64\nidentifier=x\n");
  Alcotest.check opt_string "none" None (G.Catalogue.base_url "name=Sente\n");
  Alcotest.check strings "an index" [ "julius"; "vcmi" ]
    (G.Catalogue.index_of_string "julius\n\n../x/y\nvcmi\n");
  let dir = folder () and programs = folder () in
  write (Filename.concat dir "index") "julius\nbroken\n";
  Sys.mkdir (Filename.concat dir "julius") 0o755;
  Sys.mkdir (Filename.concat dir "broken") 0o755;
  write
    (Filename.concat dir "julius/julius.toml")
    "title = \"Julius\"\n\
     categories = [\"games\"]\n\n\
     [game]\n\
     title = \"Caesar III\"\n\
     released = 1998-09-30\n\
     store = \"https://example.org/caesar_3\"\n\
     cover = \"cover.jpg\"\n\
     logo = \"logo.png\"\n\
     screenshots = [\"screenshot-1.jpg\", \"missing.jpg\"]\n\
     description = \"\"\"\n\
     A city.\n\
     Rome.\n\
     \"\"\"\n";
  List.iter
    (fun name -> write (Filename.concat dir ("julius/" ^ name)) "")
    [ "cover.jpg"; "logo.png"; "screenshot-1.jpg" ];
  write (Filename.concat dir "broken/broken.toml") "[game]\ntitle = 1\n";
  (match G.Catalogue.read ~folder:dir ~programs with
  | [ ({ kind = Native n; _ } as g) ] ->
      Alcotest.check Alcotest.string "its title" "Caesar III" (G.Game.title g);
      Alcotest.check Alcotest.string "its date" "1998-09-30" g.date;
      Alcotest.check opt_string "what plays it, of another title"
        (Some "Julius") n.engine;
      Alcotest.check opt_string "where it is sold"
        (Some "https://example.org/caesar_3") n.store;
      Alcotest.check opt_string "its cover"
        (Some (Filename.concat dir "julius/cover.jpg"))
        n.cover;
      Alcotest.check opt_string "no background" None n.background;
      Alcotest.(check (list (option string)))
        "its screenshots, and a place for the one not here"
        [ Some (Filename.concat dir "julius/screenshot-1.jpg"); None ]
        n.screenshots;
      Alcotest.check Alcotest.bool "no run while it is not installed" true
        (Option.is_none n.run);
      Alcotest.check Alcotest.string "line breaks" "A city.\nRome."
        g.description
  | games -> Alcotest.failf "%d games, not Caesar III alone" (List.length games));
  Sys.mkdir (Filename.concat programs "games") 0o755;
  write
    (Filename.concat programs "games/julius.toml")
    "program = \"julius/Julius\"\n\
     signature = \"application/x-vnd.julius\"\n\
     window = [\"--windowed\"]\n\
     full-screen = [\"--fullscreen\", \"--high\"]\n\n\
     [data]\n\
     name = \"Caesar III\"\n\
     check = \"c3.eng\"\n\n\
     [[data.downloads]]\n\
     path = \"a\"\n\
     url = \"https://example.org/all.zip\"\n\
     offset = 0\n\
     size = 5\n\
     digest = \"abc\"\n\n\
     [[data.downloads]]\n\
     path = \"data/b\"\n\
     url = \"https://example.org/all.zip\"\n\
     offset = 5\n\
     size = 6\n\
     digest = \"def\"\n";
  write
    (Filename.concat programs "games/xonotic.toml")
    "program = \"xonotic/xonotic\"\nsignature = \"application/x-vnd.xonotic\"\n";
  match G.Catalogue.read ~folder:dir ~programs with
  | [
   ({ kind = Native { run = Some r; _ }; _ } as g);
   ({ kind = Native { run = Some _; _ }; _ } as alone);
  ] ->
      Alcotest.check Alcotest.string "still its title" "Caesar III"
        (G.Game.title g);
      Alcotest.check Alcotest.string "its program"
        (Filename.concat programs "games/julius/Julius")
        r.program;
      Alcotest.check opt_string "its files" (Some "Caesar III") r.data;
      Alcotest.check opt_string "known by" (Some "c3.eng") r.data_check;
      Alcotest.check strings "what is downloaded for it" [ "a"; "data/b" ]
        (List.map (fun (f : D.file) -> f.path) r.downloads);
      Alcotest.check strings "its options in a window" [ "--windowed" ] r.window;
      Alcotest.check strings "and in full screen"
        [ "--fullscreen"; "--high" ]
        r.full_screen;
      Alcotest.check Alcotest.string
        "one installed that the catalogue lacks, by its package" "xonotic"
        (G.Game.title alone)
  | games ->
      Alcotest.failf "%d games, not Caesar III and Xonotic" (List.length games)

(* Each engine's run file, as its package installs it, reads as Games reads
   it. *)
let run_files () =
  let ports = "../package/ports" and programs = folder () in
  Sys.mkdir (Filename.concat programs "games") 0o755;
  let engines =
    List.filter
      (fun port -> Sys.file_exists (Filename.concat ports (port ^ "/run.toml")))
      (List.sort String.compare (Array.to_list (Sys.readdir ports)))
  in
  List.iter
    (fun port ->
      write
        (Filename.concat programs ("games/" ^ port ^ ".toml"))
        (In_channel.with_open_bin
           (Filename.concat ports (port ^ "/run.toml"))
           In_channel.input_all))
    engines;
  Alcotest.(check bool) "there are some" true (List.length engines > 10);
  let read =
    List.filter_map
      (fun (g : G.Game.t) ->
        match g.kind with
        | Native { package; run = Some _; _ } -> Some package
        | Native { run = None; _ } | Console _ -> None)
      (G.Catalogue.read ~folder:(folder ()) ~programs)
  in
  Alcotest.check strings "every one" engines read

let available () =
  let dir = folder () in
  Sys.mkdir (Filename.concat dir "games") 0o755;
  write
    (Filename.concat dir "games/julius.toml")
    "program = \"julius/Julius\"\nsignature = \"x\"\n";
  write (Filename.concat dir "index") "julius\nvcmi\nhalf_life\n";
  List.iter
    (fun package ->
      Sys.mkdir (Filename.concat dir package) 0o755;
      write
        (Filename.concat dir (package ^ "/" ^ package ^ ".toml"))
        (Printf.sprintf "[game]\ntitle = %S\ndescription = \"A game.\"\n"
           package))
    [ "julius"; "vcmi"; "half_life" ];
  let games = G.Catalogue.read ~folder:dir ~programs:dir in
  let check what expected repository =
    Alcotest.check strings what expected
      (List.map G.Game.title (G.Catalogue.available repository games))
  in
  check "what is installed stays, offered or not" [ "julius" ] (Enabled []);
  check "what is offered shows" [ "julius"; "vcmi" ]
    (Enabled [ "vcmi"; "dune" ]);
  check "both"
    [ "julius"; "vcmi"; "half_life" ]
    (Enabled [ "julius"; "vcmi"; "half_life" ]);
  check "all of the catalogue while the repository is disabled"
    [ "julius"; "vcmi"; "half_life" ]
    Disabled

let console_names () =
  let names ids = G.Console.names (List.map console ids) in
  Alcotest.check Alcotest.string "none" "" (names []);
  Alcotest.check Alcotest.string "one" "NES" (names [ "nes" ]);
  Alcotest.check Alcotest.string "two" "NES and Nintendo 64"
    (names [ "nes"; "n64" ]);
  Alcotest.check Alcotest.string "three, as a sentence lists them"
    "Mega Drive, Master System and Game Gear"
    (names [ "md"; "sms"; "gg" ])

let added () =
  let paths = List.map (fun (g : G.Game.t) -> g.path) in
  let check what expected library games =
    Alcotest.(check (list string))
      what
      (paths (List.map game expected))
      (paths (G.Library.added (List.map game library) (List.map game games)))
  in
  check "none" [] [] [];
  check "all, in their order" [ "Sonic"; "Columns" ] [] [ "Sonic"; "Columns" ];
  check "not one there already" [ "Columns" ] [ "Sonic" ] [ "Sonic"; "Columns" ];
  check "one given twice, once" [ "Sonic" ] [] [ "Sonic"; "Sonic" ]

let console_ids () =
  let kept what expected consoles =
    Alcotest.(check (list string))
      what expected
      (List.map
         (fun (c : G.Console.t) -> c.id)
         (G.Console.of_ids (G.Console.to_ids consoles)))
  in
  kept "none" [] [];
  kept "one" [ "gg" ] [ console "gg" ];
  kept "in the consoles' order" [ "md"; "n64" ] [ console "n64"; console "md" ];
  kept "all"
    (List.map (fun (c : G.Console.t) -> c.id) G.Console.all)
    G.Console.all;
  Alcotest.(check int)
    "one Games does not know is left out" 1
    (List.length (G.Console.of_ids "saturn nes"))

let repository () =
  let offers what expected repository package =
    Alcotest.(check bool) what expected (G.Repository.offers repository package)
  in
  offers "what it has" true (Enabled [ "julius"; "vcmi" ]) "vcmi";
  offers "not what it lacks" false (Enabled [ "julius" ]) "vcmi";
  offers "nothing before its cache is fetched" false (Enabled []) "julius";
  offers "nothing while disabled" false Disabled "julius"

(* Each emulator plays some console's games, and each console's emulator is
   one Games knows, so the sidebar and the emulators' pages agree. Its first
   console's large picture is the one its page in the settings shows. *)
let emulators_consoles () =
  List.iter
    (fun (e : G.Emulator.t) ->
      Alcotest.(check bool)
        (e.name ^ " plays a console's games")
        true
        (not (List.is_empty (G.Console.of_emulator e)));
      List.iteri
        (fun i (c : G.Console.t) ->
          if i = 0 then
            Alcotest.(check bool)
              (c.name ^ " has a large picture")
              true
              (Sys.file_exists
                 ("../package/src/data/consoles/" ^ c.id ^ "-large.png")))
        (G.Console.of_emulator e))
    G.Emulator.all;
  Alcotest.check strings "Genesis Plus GX's" [ "md"; "sms"; "gg" ]
    (List.map
       (fun (c : G.Console.t) -> c.id)
       (G.Console.of_emulator G.Emulator.genesis_plus_gx))

let thumbnails () =
  Alcotest.check Alcotest.string "libretro's URL"
    "https://raw.githubusercontent.com/libretro-thumbnails/Sega_-_Mega_Drive_-_Genesis/master/Named_Boxarts/Sonic%20_%20Knuckles%20%28World%29.png"
    (G.Thumbnail.url (console "md") Boxart ~name:"Sonic & Knuckles (World)");
  Alcotest.check Alcotest.string "kept by console"
    "/cache/Snaps/gg/Sonic _ Tails.png"
    (G.Thumbnail.file ~cache:"/cache" (console "gg") Snap ~name:"Sonic / Tails");
  let dir = folder () in
  let empty = Filename.concat dir "none.png" in
  write empty "";
  Alcotest.check opt_string "looked for, and there is none" None
    (G.Thumbnail.picture empty);
  Alcotest.check opt_string "not fetched yet" None
    (G.Thumbnail.picture (Filename.concat dir "x.png"))

let players () =
  Alcotest.check Alcotest.string "one a game"
    "application/x-vnd.sente-games-player-83242b98"
    (G.Player.signature
       "/boot/home/config/non-packaged/data/Games/Games/Mega Drive/Sonic.md");
  Alcotest.check Alcotest.bool "another for another game" false
    (String.equal (G.Player.signature "/a.md") (G.Player.signature "/b.md"))

let played () =
  let date _ = "Dec 9, 2026" in
  let last = Ptime.of_float_s 1.8e9 in
  Alcotest.check Alcotest.string "never" ""
    (G.Played.text ~date ~last:None ~minutes:0);
  Alcotest.check Alcotest.string "a moment" "Last played Dec 9, 2026"
    (G.Played.text ~date ~last ~minutes:1);
  Alcotest.check Alcotest.string "minutes"
    "Last played Dec 9, 2026, 89 minutes played"
    (G.Played.text ~date ~last ~minutes:89);
  Alcotest.check Alcotest.string "hours"
    "Last played Dec 9, 2026, 1.5 hours played"
    (G.Played.text ~date ~last ~minutes:90)

(* What needs Haiku's own files is tried in the guest alone. *)
let only_on_haiku () =
  if not (Sys.file_exists "/boot/system") then Alcotest.skip ()

let from_cartridge () =
  only_on_haiku ();
  let home = folder () in
  let in_home p = Filename.concat home p in
  List.iter
    (fun p -> Sys.mkdir (in_home p) 0o755)
    [ "settings"; "data"; "cache" ];
  let folders : G.Cartridge.folders =
    {
      settings = in_home "settings";
      data = in_home "data";
      cache = in_home "cache";
    }
  in
  List.iter
    (fun p -> Sys.mkdir (in_home p) 0o755)
    [
      "settings/Cartridge";
      "data/Cartridge";
      "data/Cartridge/Games";
      "data/Cartridge/Games/Mega Drive";
      "cache/Cartridge";
      "cache/Cartridge/Players";
      "cache/Cartridge/Covers";
    ];
  let rom = in_home "data/Cartridge/Games/Mega Drive/sonic.md" in
  write rom "123456789";
  write (in_home "cache/Cartridge/Players/x") "";
  let sonic = { (game "Sonic (USA)") with path = rom } in
  let library = in_home "settings/Cartridge/Library" in
  (match
     Guitype_haiku.Message.write library
       (G.Library.to_message [ sonic ]
       @ [ ("frame", Rect (10., 20., 810., 620.)) ])
   with
  | Ok () -> ()
  | Error e -> Alcotest.failf "no library: %s" (Guitype_haiku.error_to_string e));
  let move () =
    match
      G.Cartridge.move folders ~game_type:"application/x-vnd.sente-game"
    with
    | Ok () -> ()
    | Error e ->
        Alcotest.failf "not moved: %s" (Guitype_haiku.error_to_string e)
  in
  move ();
  let exists p = Sys.file_exists (in_home p) in
  Alcotest.check Alcotest.bool "the games moved" true
    (exists "data/Games/Games/Mega Drive/sonic.md");
  Alcotest.check Alcotest.bool "the covers kept" true
    (exists "cache/Games/Covers");
  Alcotest.check Alcotest.bool "Cartridge's players gone" false
    (exists "cache/Games/Players");
  Alcotest.check Alcotest.bool "nothing left of Cartridge" false
    (exists "settings/Cartridge" || exists "data/Cartridge");
  let moved_rom = in_home "data/Games/Games/Mega Drive/sonic.md" in
  (match Guitype_haiku.Message.read (in_home "settings/Games/Library") with
  | Ok m ->
      Alcotest.check strings "the library names them there" [ moved_rom ]
        (List.map (fun (g : G.Game.t) -> g.path) (G.Library.of_message m))
  | Error e -> Alcotest.failf "no library: %s" (Guitype_haiku.error_to_string e));
  (match Guitype_haiku.Message.read (in_home "settings/Games settings") with
  | Ok m -> (
      match Message.find "main window frame" m with
      | [ Rect (l, t, _, _) ] ->
          Alcotest.check
            Alcotest.(pair (float 0.) (float 0.))
            "the window's frame" (10., 20.) (l, t)
      | _ -> Alcotest.fail "no frame")
  | Error e ->
      Alcotest.failf "no settings: %s" (Guitype_haiku.error_to_string e));
  (match Guitype_haiku.Attribute.read ~name:"BEOS:TYPE" moved_rom with
  | Some (String t) ->
      Alcotest.check Alcotest.string "a game's type"
        "application/x-vnd.sente-game" t
  | Some (Int32 _ | Int64 _ | Time _) | None -> Alcotest.fail "no type");
  Sys.mkdir (in_home "settings/Cartridge") 0o755;
  move ();
  Alcotest.check Alcotest.bool "once: a Cartridge folder made since stays" true
    (exists "settings/Cartridge")

(* A stand-in for innoextract, which unpacks what its "installer", a script of
   the test's, says. *)
let installers () =
  let dir = folder () in
  let at name = Filename.concat dir name in
  let command = at "innoextract" in
  write command
    {|#!/bin/sh
for last; do :; done
case "$*" in *--list-languages*) echo " - de-DE"; echo "en-US "; exit 0 ;; esac
while [ $# -gt 0 ]; do
  case $1 in
  --output-dir) into=$2; shift ;;
  --language) language=$2; shift ;;
  esac
  shift
done
cd "$into" && language=$language . "$last"
|};
  Unix.chmod command 0o755;
  let unpack ?(pause = Domain.cpu_relax) ~into script =
    write (at "setup.exe") script;
    G.Installer.unpack ~command ~pause ~check:"C3.eng" ~into:(at into)
      (at "setup.exe")
  in
  let error =
    Alcotest.testable
      (fun f e -> Format.pp_print_string f (G.Installer.error_to_string e))
      (fun a b ->
        String.equal
          (G.Installer.error_to_string a)
          (G.Installer.error_to_string b))
  in
  let outcome = Alcotest.(result unit error) in
  let read name = In_channel.with_open_bin (at name) In_channel.input_all in
  Alcotest.check outcome "unpacked" (Ok ())
    (unpack ~into:"Caesar III"
       "mkdir -p app/sound; echo $language > app/c3.ENG; : > app/sound/a.wav");
  Alcotest.check Alcotest.string "in English" "en-US\n"
    (read "Caesar III/c3.ENG");
  Alcotest.check Alcotest.bool "its folders too" true
    (Sys.file_exists (at "Caesar III/sound/a.wav"));
  write (at "Caesar III/save.sav") "mine";
  Alcotest.check outcome "into a folder that is there" (Ok ())
    (unpack ~into:"Caesar III" "mkdir sound; echo new > c3.eng; : > sound/b.wav");
  Alcotest.check Alcotest.string "whose saves stay" "mine"
    (read "Caesar III/save.sav");
  Alcotest.check Alcotest.bool "and both sounds" true
    (Sys.file_exists (at "Caesar III/sound/a.wav")
    && Sys.file_exists (at "Caesar III/sound/b.wav"));
  let refused what expected script =
    Alcotest.check outcome what (Error expected) (unpack ~into:"Other" script);
    Alcotest.check Alcotest.bool "nothing is left" false
      (Sys.file_exists (at "Other") || Sys.file_exists (at "Other.unpacking"))
  in
  refused "another game's" Another_game ": > heroes3.exe";
  refused "a part missing" (Missing_part "setup-1.bin")
    {|echo 'Warning: x'; echo ' error reason: could not open slice 0: "setup-1.bin": bad'; exit 2|};
  refused "no installer" Not_an_installer
    "echo 'Not a supported Inno Setup installer!'; exit 2";
  refused "out of room" (Failed "No space left")
    "echo 'Warning: y'; echo 'No space left'; echo 'Done with 1 error.'; exit 2";
  let exception Stopped in
  (match
     unpack ~into:"Other" ~pause:(fun () -> raise Stopped) "exec sleep 30"
   with
  | exception Stopped -> ()
  | Ok () | Error _ -> Alcotest.fail "not stopped");
  Alcotest.check Alcotest.bool "nothing is left once stopped" false
    (Sys.file_exists (at "Other.unpacking"));
  Alcotest.check
    Alcotest.(list bool)
    "known by their names" [ true; true; false ]
    (List.map G.Installer.is_installer [ "a.exe"; "A.EXE"; "a-1.bin" ])

let native ?(window = []) ?(full_screen = []) package : G.Game.t =
  {
    (game package) with
    path = "/catalogue/" ^ package;
    kind =
      Native
        {
          package;
          engine = None;
          store = None;
          cover = None;
          background = None;
          logo = None;
          screenshots = [];
          run =
            Some
              {
                program = "/games/" ^ package;
                signature = "application/x-vnd." ^ package;
                window;
                full_screen;
                data = None;
                data_check = None;
                data_help = None;
                downloads = [];
              };
        };
  }

let display =
  Alcotest.testable
    (fun f (d : G.Game_settings.display) ->
      Format.pp_print_string f
        (match d with Window -> "window" | Full_screen -> "full screen"))
    (fun a b ->
      match (a, b) with
      | G.Game_settings.Window, G.Game_settings.Window
      | Full_screen, Full_screen ->
          true
      | (Window | Full_screen), _ -> false)

let game_settings () =
  let module S = G.Game_settings in
  let sonic = game "Sonic"
  and julius =
    native "julius" ~window:[ "--windowed" ] ~full_screen:[ "--fullscreen" ]
  in
  Alcotest.check display "a window, unless set" Window (S.display S.empty sonic);
  let s = S.set (S.set S.empty sonic Full_screen) julius Full_screen in
  Alcotest.check display "set" Full_screen (S.display s sonic);
  Alcotest.check display "each game its own" Window
    (S.display s (game "Columns"));
  Alcotest.check display "set back" Window
    (S.display (S.set s sonic Window) sonic);
  Alcotest.check display
    "a native game by its package, wherever its catalogue is" Full_screen
    (S.display s { julius with path = "/elsewhere/julius" });
  Alcotest.check display "a console game by its file, not its package's name"
    Window
    (S.display s (game "julius"));
  let s = S.of_message (S.to_message s) in
  Alcotest.check display "kept in its file" Full_screen (S.display s sonic);
  Alcotest.check display "both kinds" Full_screen (S.display s julius);
  Alcotest.check display "an empty file" Window
    (S.display (S.of_message []) sonic);
  Alcotest.check strings "the player's option" [ "--full-screen" ]
    (S.options sonic Full_screen);
  Alcotest.check strings "none in a window" [] (S.options sonic Window);
  Alcotest.check strings "the engine's own" [ "--fullscreen" ]
    (S.options julius Full_screen);
  Alcotest.check strings "in a window too, as an engine may keep full screen"
    [ "--windowed" ] (S.options julius Window);
  Alcotest.check strings "none named" []
    (S.options (native "weather") Full_screen)

let history () =
  let module H = G.History in
  let go place = H.go ~equal:String.equal place in
  let keep gone =
    H.keep ~equal:String.equal
      ~there:(fun place -> not (List.mem place gone))
      ~instead:(fun _ -> "shelf")
  in
  let rec all step t =
    match step t with None -> [] | Some t -> H.now t :: all step t
  in
  let is name ~behind ~now ~ahead t =
    Alcotest.check strings (name ^ ", behind") behind (all H.back t);
    Alcotest.(check string) (name ^ ", now") now (H.now t);
    Alcotest.check strings (name ^ ", ahead") ahead (all H.forward t)
  in
  let step f t = Option.value (f t) ~default:t in
  let been = H.make "shelf" |> go "a" |> go "shelf" |> go "b" in
  is "gone to" ~behind:[ "shelf"; "a"; "shelf" ] ~now:"b" ~ahead:[] been;
  is "where it is already" ~behind:[ "shelf"; "a"; "shelf" ] ~now:"b" ~ahead:[]
    (go "b" been);
  is "back" ~behind:[ "a"; "shelf" ] ~now:"shelf" ~ahead:[ "b" ]
    (step H.back been);
  is "elsewhere from there" ~behind:[ "shelf"; "a"; "shelf" ] ~now:"c" ~ahead:[]
    (go "c" (step H.back been));
  is "changed" ~behind:[ "shelf"; "a"; "shelf" ] ~now:"B" ~ahead:[]
    (H.change String.uppercase_ascii been);
  is "all there" ~behind:[ "shelf"; "a"; "shelf" ] ~now:"b" ~ahead:[]
    (keep [] been);
  is "the one shown gone" ~behind:[ "a"; "shelf" ] ~now:"shelf" ~ahead:[]
    (keep [ "b" ] been);
  is "one behind gone" ~behind:[ "shelf" ] ~now:"b" ~ahead:[]
    (keep [ "a" ] been);
  is "one ahead gone" ~behind:[ "a"; "shelf" ] ~now:"shelf" ~ahead:[]
    (keep [ "b" ] (step H.back been));
  is "all but the shelf gone" ~behind:[] ~now:"shelf" ~ahead:[]
    (keep [ "a"; "b" ] been)

let () =
  Alcotest.run "games"
    [
      ( "games",
        [
          Alcotest.test_case "consoles" `Quick consoles;
          Alcotest.test_case "each has its emulator" `Quick emulators;
          Alcotest.test_case "titles and years" `Quick years;
          Alcotest.test_case "the database" `Quick database;
          Alcotest.test_case "CRC-32" `Quick crc;
          Alcotest.test_case "identify" `Quick identify;
          Alcotest.test_case "adopt" `Quick adopt;
          Alcotest.test_case "files added" `Quick files;
          Alcotest.test_case "games added once" `Quick added;
          Alcotest.test_case "the library file" `Quick messages;
          Alcotest.test_case "the catalogue" `Quick catalogue;
          Alcotest.test_case "downloads read" `Quick downloads_read;
          Alcotest.test_case "downloads" `Quick downloads;
          Alcotest.test_case "downloads go on" `Quick downloads_go_on;
          Alcotest.test_case "downloads fail" `Quick downloads_fail;
          Alcotest.test_case "installers" `Quick installers;
          Alcotest.test_case "each engine's run file" `Quick run_files;
          Alcotest.test_case "what can be installed" `Quick available;
          Alcotest.test_case "Sente's repository" `Quick repository;
          Alcotest.test_case "consoles named in a sentence" `Quick console_names;
          Alcotest.test_case "consoles kept in a setting" `Quick console_ids;
          Alcotest.test_case "each emulator's consoles" `Quick
            emulators_consoles;
          Alcotest.test_case "thumbnails" `Quick thumbnails;
          Alcotest.test_case "players" `Quick players;
          Alcotest.test_case "play time" `Quick played;
          Alcotest.test_case "each game's settings" `Quick game_settings;
          Alcotest.test_case "back and forward" `Quick history;
          Alcotest.test_case "Cartridge's files" `Quick from_cartridge;
        ] );
    ]
