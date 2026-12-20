(** A title over its picture, or its logo, or beside its cover or icon. The
    picture is cut to 1920 by 620, whatever the banner's width; a banner with an
    icon is a strip of one height. *)

val make :
  ?background:string option Guitype.Reactive.accessor ->
  ?logo:string option Guitype.Reactive.accessor ->
  ?cover:string option Guitype.Reactive.accessor ->
  ?icon:Guitype.Icon.source option Guitype.Reactive.accessor ->
  children:string Guitype.Reactive.accessor list ->
  unit ->
  Guitype.View.t
