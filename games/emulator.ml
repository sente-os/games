type t = { name : string; package : string; credit : string }

let genesis_plus_gx =
  {
    name = "Genesis Plus GX";
    package = "genesis_plus_gx_libretro";
    credit =
      "\u{a9} 1998\u{2013}2003 Charles MacDonald, 2007\u{2013}2026 Eke-Eke, \
       under its own licence, which forbids commercial use.";
  }

let fceumm =
  {
    name = "FCEUmm";
    package = "fceumm_libretro";
    credit =
      "\u{a9} Xodnizel, CaH4e3 and the FCEU and libretro teams, under the GNU \
       GPL, version 2.";
  }

let mupen64plus_next =
  {
    name = "Mupen64Plus-Next";
    package = "mupen64plus_next_libretro";
    credit =
      "\u{a9} Hacktarux, richard42g and the Mupen64Plus and libretro teams, \
       under the GNU GPL, version 2, with the pictures of GLideN64, \u{a9} \
       Sergey Lipskiy and its contributors, and of Angrylion, \u{a9} \
       Angrylion, ata4 and its contributors.";
  }

let all = [ genesis_plus_gx; fceumm; mupen64plus_next ]
let equal a b = String.equal a.package b.package

(* The player's places for a core, as Emulator.cpp has them: the user's, then
   the system's, each the non-packaged one first. *)
let core_folders =
  [
    "/boot/home/config/non-packaged/add-ons/libretro";
    "/boot/home/config/add-ons/libretro";
    "/boot/system/non-packaged/add-ons/libretro";
    "/boot/system/add-ons/libretro";
  ]

let installed e =
  List.exists
    (fun folder -> Sys.file_exists (Filename.concat folder (e.package ^ ".so")))
    core_folders
