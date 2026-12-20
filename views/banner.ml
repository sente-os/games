module R = Guitype.Reactive
module Color = Guitype.Color
module Drawing = Guitype.Drawing
module Canvas = Guitype.Canvas

(* A picture's banner is as wide for its height as the pictures are cut, so all
   of one shows at any width: 1920 by 620, as Steam's are. An icon's is no
   taller than it needs. *)
let picture_shape = 620. /. 1920.
let icon_height = 16.

(* A logo or a cover keeps its size as the picture grows. *)
let tallest_over = 13.
let black = Drawing.Rgb Color.black
let white = Drawing.Rgb Color.white

let at_bottom ({ left; bottom; _ } : Drawing.rect) ~width ~height : Drawing.rect
    =
  { left; top = bottom -. height; right = left +. width; bottom }

let fitted picture area =
  let { Drawing.left; top; right; bottom } = Drawing.fitted picture area in
  at_bottom area ~width:(right -. left) ~height:(bottom -. top)

let draw_background ({ width; height; _ } : Drawing.size) picture =
  let whole : Drawing.rect =
    { left = 0.; top = 0.; right = width; bottom = height }
  in
  [
    Drawing.picture picture whole;
    Drawing.gradient whole
      ({ x = 0.; y = height *. 0.6 }, Faded (Panel, 0.))
      ({ x = 0.; y = height }, Panel);
    Drawing.gradient whole
      ({ x = 0.; y = 0. }, Faded (black, 0.65))
      ({ x = width *. 0.6; y = 0. }, Faded (black, 0.));
  ]

let draw ~background ~logo ~cover ~icon ~title
    ({ width; height; em; read; _ } as size : Drawing.size) =
  let picture file = Option.bind file (fun file -> read file) in
  let background = picture background in
  let margin = em *. 1.5 in
  let area : Drawing.rect =
    let bottom = height -. margin in
    {
      left = margin;
      top = Float.max margin (bottom -. (em *. tallest_over));
      right = width *. 0.45;
      bottom;
    }
  in
  let titled left y =
    let color = match background with Some _ -> white | None -> Panel_text in
    Drawing.text ~bold:true
      ~within:(Float.max 0. (width -. margin -. left))
      color ~size:(em *. 2.5) { x = left; y } title
  in
  let bottom = area.bottom -. (em *. 1.6) in
  let over =
    match (picture logo, picture cover, icon) with
    | Some logo, _, _ -> [ Drawing.picture logo (fitted logo area) ]
    | None, Some cover, _ ->
        let box =
          { area with right = area.left +. (area.bottom -. area.top) }
        in
        let frame = fitted cover box in
        [ Drawing.picture cover frame; titled (frame.right +. margin) bottom ]
    | None, None, Some icon ->
        let size = Float.round (em *. 16. /. 3.) in
        let frame = at_bottom area ~width:size ~height:size in
        [
          Drawing.icon icon frame;
          titled (frame.right +. em) ((frame.top +. frame.bottom) /. 2.);
        ]
    | None, None, None -> [ titled area.left bottom ]
  in
  Option.fold background ~none:[] ~some:(draw_background size) @ over

let make ?(background = R.Const None) ?(logo = R.Const None)
    ?(cover = R.Const None) ?(icon = R.Const None) ~children () =
  R.untrack @@ fun () ->
  let draw size =
    draw ~background:(R.get background) ~logo:(R.get logo) ~cover:(R.get cover)
      ~icon:(R.get icon)
      ~title:(String.concat "" (List.map R.get children))
      size
  in
  let height { Drawing.width; em; _ } =
    match R.get icon with
    | Some _ -> icon_height
    | None -> width /. em *. picture_shape
  in
  Canvas.make ~width:(Const 20.) ~height:(Const height) ~draw:(Const draw) ()
