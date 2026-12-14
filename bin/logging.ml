(* Games' own log source, on which the library's window writes what went
   wrong. *)

let src = Logs.Src.create "games" ~doc:"Games, the library's window"

include (val Logs.src_log src : Logs.LOG)
