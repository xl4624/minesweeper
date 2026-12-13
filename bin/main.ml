module S = Tiny_httpd

let getenv_required name =
  match Sys.getenv_opt name with
  | Some v -> v
  | None ->
    Printf.eprintf "error: %s must be set\n" name;
    exit 2
;;

let profile_url = getenv_required "PROFILE_URL"

let assets_dir =
  match Sys.getenv_opt "ASSETS_DIR" with
  | Some d -> d
  | None -> "assets"
;;

let state_file =
  match Sys.getenv_opt "STATE_FILE" with
  | Some f -> f
  | None -> "state.bin"
;;

let port =
  match Sys.getenv_opt "PORT" with
  | Some s -> int_of_string s
  | None -> 8080
;;

let min_click_interval_s =
  match Sys.getenv_opt "MIN_CLICK_INTERVAL_S" with
  | Some s -> float_of_string s
  | None -> 1.0
;;

let log_file =
  match Sys.getenv_opt "LOG_FILE" with
  | Some f -> f
  | None -> "mines.log"
;;

let log_max_bytes =
  match Sys.getenv_opt "LOG_MAX_BYTES" with
  | Some s -> int_of_string s
  | None -> 1_000_000
;;

module Rate_limit = struct
  type t =
    { last_click : (string, float) Hashtbl.t
    ; mutex : Mutex.t
    ; min_interval : float
    }

  let create ~min_interval =
    { last_click = Hashtbl.create 256; mutex = Mutex.create (); min_interval }
  ;;

  (* Returns true if the action is allowed. Updates last-click time on allow. *)
  let allow t ip =
    Mutex.lock t.mutex;
    Fun.protect
      ~finally:(fun () -> Mutex.unlock t.mutex)
      (fun () ->
         let now = Unix.gettimeofday () in
         match Hashtbl.find_opt t.last_click ip with
         | Some last when now -. last < t.min_interval -> false
         | _ ->
           Hashtbl.replace t.last_click ip now;
           true)
  ;;
end

(* Append-only log with size cap. When the active file passes [max_bytes],
   it is renamed to [<path>.old] (overwriting any prior .old) and a fresh
   file is opened. Total on-disk usage is therefore bounded by ~2*max_bytes. *)
module Logger = struct
  type t =
    { path : string
    ; max_bytes : int
    ; mutable oc : out_channel
    ; mutable bytes : int
    ; mutex : Mutex.t
    }

  let open_append path =
    let oc = open_out_gen [ Open_wronly; Open_append; Open_creat ] 0o644 path in
    let bytes = try (Unix.stat path).st_size with _ -> 0 in
    oc, bytes
  ;;

  let create ~path ~max_bytes =
    let oc, bytes = open_append path in
    { path; max_bytes; oc; bytes; mutex = Mutex.create () }
  ;;

  let rotate_locked t =
    close_out_noerr t.oc;
    (try Sys.rename t.path (t.path ^ ".old") with _ -> ());
    let oc, bytes = open_append t.path in
    t.oc <- oc;
    t.bytes <- bytes
  ;;

  let log t fmt =
    Printf.ksprintf
      (fun msg ->
         let tm = Unix.localtime (Unix.gettimeofday ()) in
         let line =
           Printf.sprintf
             "%04d-%02d-%02d %02d:%02d:%02d %s\n"
             (tm.Unix.tm_year + 1900)
             (tm.tm_mon + 1)
             tm.tm_mday
             tm.tm_hour
             tm.tm_min
             tm.tm_sec
             msg
         in
         let len = String.length line in
         Mutex.lock t.mutex;
         Fun.protect
           ~finally:(fun () -> Mutex.unlock t.mutex)
           (fun () ->
              if t.bytes + len > t.max_bytes then rotate_locked t;
              (try
                 output_string t.oc line;
                 flush t.oc;
                 t.bytes <- t.bytes + len
               with _ -> ()));
         prerr_string line)
      fmt
  ;;
end

let client_ip req =
  let headers = S.Request.headers req in
  match S.Headers.get "x-forwarded-for" headers with
  | Some xff ->
    (* Caddy appends the real peer to the right end of XFF, so the rightmost
       entry is the IP it observed. The leftmost is whatever the client sent
       and is spoofable. *)
    (match List.rev (String.split_on_char ',' xff) with
     | last :: _ -> String.trim last
     | [] -> "?")
  | None ->
    (match S.Request.client_addr req with
     | Unix.ADDR_INET (a, _) -> Unix.string_of_inet_addr a
     | Unix.ADDR_UNIX s -> "unix:" ^ s)
;;

let sprites : (string, string) Hashtbl.t = Hashtbl.create 16

let read_file path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let buf = Bytes.create len in
  really_input ic buf 0 len;
  close_in ic;
  Bytes.unsafe_to_string buf
;;

let load_sprites () =
  let names =
    [ "covered"
    ; "0"
    ; "1"
    ; "2"
    ; "3"
    ; "4"
    ; "5"
    ; "6"
    ; "7"
    ; "8"
    ; "mine"
    ; "mine_exploded"
    ; "flag"
    ; "flag_button"
    ]
  in
  List.iter
    (fun name ->
       let path = Filename.concat assets_dir (name ^ ".png") in
       Hashtbl.replace sprites name (read_file path))
    names
;;

let no_cache =
  [ "Cache-Control", "no-cache, no-store, must-revalidate"
  ; "Pragma", "no-cache"
  ; "Expires", "0"
  ]
;;

let png_response body =
  let headers = ("Content-Type", "image/png") :: no_cache in
  S.Response.make_raw ~headers ~code:200 body
;;

let svg_response body =
  let headers = ("Content-Type", "image/svg+xml; charset=utf-8") :: no_cache in
  S.Response.make_raw ~headers ~code:200 body
;;

let redirect_response url =
  let headers = ("Location", url) :: no_cache in
  S.Response.make_raw ~headers ~code:302 ""
;;

(* Approximates shields.io flat style. Char width is approximated at 7px
   for Verdana 11; fine for short ASCII labels and integer values. *)
let badge_svg ~label ~value ~color =
  let char_w = 7 in
  let pad = 6 in
  let label_w = (String.length label * char_w) + (2 * pad) in
  let value_w = (String.length value * char_w) + (2 * pad) in
  let total_w = label_w + value_w in
  let label_cx = label_w / 2 in
  let value_cx = label_w + (value_w / 2) in
  Printf.sprintf
    "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%d\" \
     height=\"20\"><linearGradient id=\"g\" x2=\"0\" y2=\"100%%\"><stop offset=\"0\" \
     stop-color=\"#bbb\" stop-opacity=\".1\"/><stop offset=\"1\" \
     stop-opacity=\".1\"/></linearGradient><clipPath id=\"c\"><rect width=\"%d\" \
     height=\"20\" rx=\"3\" fill=\"#fff\"/></clipPath><g clip-path=\"url(#c)\"><rect \
     width=\"%d\" height=\"20\" fill=\"#555\"/><rect x=\"%d\" width=\"%d\" height=\"20\" \
     fill=\"%s\"/><rect width=\"%d\" height=\"20\" fill=\"url(#g)\"/></g><g \
     fill=\"#fff\" text-anchor=\"middle\" font-family=\"Verdana,Geneva,sans-serif\" \
     font-size=\"11\"><text x=\"%d\" y=\"15\" fill=\"#010101\" \
     fill-opacity=\".3\">%s</text><text x=\"%d\" y=\"14\">%s</text><text x=\"%d\" \
     y=\"15\" fill=\"#010101\" fill-opacity=\".3\">%s</text><text x=\"%d\" \
     y=\"14\">%s</text></g></svg>"
    total_w
    total_w
    label_w
    label_w
    value_w
    color
    total_w
    label_cx
    label
    label_cx
    label
    value_cx
    value
    value_cx
    value
;;

let cell_handler game r c _req =
  if not (Game.in_bounds r c)
  then S.Response.make_string ~code:404 (Ok "out of range")
  else (
    let sprite = Game.with_lock game (fun () -> Game.sprite_for game r c) in
    let body = Hashtbl.find sprites sprite in
    png_response body)
;;

let click_handler game limiter logger r c req =
  let ip = client_ip req in
  if Rate_limit.allow limiter ip
  then (
    let restarted, outcome = Game.click game r c in
    Logger.log
      logger
      "click ip=%s r=%d c=%d allowed restarted=%b outcome=%s"
      ip
      r
      c
      restarted
      (Game.string_of_click_outcome outcome))
  else Logger.log logger "click ip=%s r=%d c=%d denied=ratelimit" ip r c;
  redirect_response profile_url
;;

let flag_handler game limiter logger r c req =
  let ip = client_ip req in
  if Rate_limit.allow limiter ip
  then (
    let restarted, outcome = Game.flag game r c in
    Logger.log
      logger
      "flag ip=%s r=%d c=%d allowed restarted=%b outcome=%s"
      ip
      r
      c
      restarted
      (Game.string_of_flag_outcome outcome))
  else Logger.log logger "flag ip=%s r=%d c=%d denied=ratelimit" ip r c;
  redirect_response profile_url
;;

let render_index () =
  let buf = Buffer.create 4096 in
  Buffer.add_string
    buf
    "<!DOCTYPE html>\n\
     <html><head><title>minesweeper</title>\n\
     <style>*{margin:0;padding:0;box-sizing:border-box}body{background:#222;color:#ddd;font-family:monospace;display:flex;flex-direction:column;align-items:center;padding:24px;gap:12px}table{border-collapse:collapse;border-spacing:0;border:0;line-height:0;font-size:0}tr,td{padding:0;border:0;line-height:0;font-size:0;vertical-align:top}a{display:block;line-height:0;text-decoration:none}img{display:block;border:0;vertical-align:top;image-rendering:pixelated;image-rendering:crisp-edges}</style>\n\
     </head><body>\n\
     <h2>minesweeper</h2>\n";
  Buffer.add_string buf "<table cellspacing=\"0\" cellpadding=\"0\" border=\"0\">\n";
  for r = 0 to Game.rows - 1 do
    Buffer.add_string buf "  <tr>";
    for c = 0 to Game.cols - 1 do
      Printf.bprintf
        buf
        "<td><a href=\"/click/%d/%d\"><img src=\"/cell/%d/%d\" width=\"32\" \
         height=\"32\" alt=\"\"/></a><a href=\"/flag/%d/%d\"><img \
         src=\"/flag_button.png\" width=\"32\" height=\"14\" alt=\"flag\"/></a></td>"
        r
        c
        r
        c
        r
        c
    done;
    Buffer.add_string buf "</tr>\n"
  done;
  Buffer.add_string buf "</table>\n<p><a href=\"/stats\">stats</a></p>\n";
  Buffer.add_string buf "</body></html>\n";
  Buffer.contents buf
;;

let index_handler _req =
  let headers = ("Content-Type", "text/html; charset=utf-8") :: no_cache in
  S.Response.make_raw ~headers ~code:200 (render_index ())
;;

let stats_handler game _req =
  let s =
    Game.with_lock game (fun () ->
      let { Game.wins; losses; status; _ } = game in
      Printf.sprintf "wins=%d losses=%d status=%s\n" wins losses (Game.string_of_status status))
  in
  S.Response.make_string (Ok s)
;;

let wins_badge_handler game _req =
  let value = Game.with_lock game (fun () -> string_of_int game.Game.wins) in
  svg_response (badge_svg ~label:"wins" ~value ~color:"#4c1")
;;

let losses_badge_handler game _req =
  let value = Game.with_lock game (fun () -> string_of_int game.Game.losses) in
  svg_response (badge_svg ~label:"losses" ~value ~color:"#e05d44")
;;

let stats_json_handler game _req =
  let body =
    Game.with_lock game (fun () ->
      let { Game.wins; losses; status; _ } = game in
      Printf.sprintf
        "{\"wins\":%d,\"losses\":%d,\"status\":\"%s\"}\n"
        wins
        losses
        (Game.string_of_status status))
  in
  let headers = ("Content-Type", "application/json") :: no_cache in
  S.Response.make_raw ~headers ~code:200 body
;;

let () =
  Random.self_init ();
  load_sprites ();
  let game = Game.load_or_fresh state_file in
  let limiter = Rate_limit.create ~min_interval:min_click_interval_s in
  let logger = Logger.create ~path:log_file ~max_bytes:log_max_bytes in
  Logger.log
    logger
    "startup port=%d state=%s log=%s log_max_bytes=%d min_click_interval_s=%g"
    port
    state_file
    log_file
    log_max_bytes
    min_click_interval_s;
  let server = S.create ~port () in
  S.add_route_handler ~meth:`GET server S.Route.(return) (fun req -> index_handler req);
  S.add_route_handler
    ~meth:`GET
    server
    S.Route.(exact "click" @/ int @/ int @/ return)
    (fun r c req -> click_handler game limiter logger r c req);
  S.add_route_handler
    ~meth:`GET
    server
    S.Route.(exact "flag" @/ int @/ int @/ return)
    (fun r c req -> flag_handler game limiter logger r c req);
  S.add_route_handler
    ~meth:`GET
    server
    S.Route.(exact "cell" @/ int @/ int @/ return)
    (fun r c req -> cell_handler game r c req);
  S.add_route_handler
    ~meth:`GET
    server
    S.Route.(exact "flag_button.png" @/ return)
    (fun _req -> png_response (Hashtbl.find sprites "flag_button"));
  S.add_route_handler
    ~meth:`GET
    server
    S.Route.(exact "stats" @/ return)
    (fun req -> stats_handler game req);
  S.add_route_handler
    ~meth:`GET
    server
    S.Route.(exact "stats.json" @/ return)
    (fun req -> stats_json_handler game req);
  S.add_route_handler
    ~meth:`GET
    server
    S.Route.(exact "wins.svg" @/ return)
    (fun req -> wins_badge_handler game req);
  S.add_route_handler
    ~meth:`GET
    server
    S.Route.(exact "losses.svg" @/ return)
    (fun req -> losses_badge_handler game req);
  (* Moves are GET links on a public page, so keep crawlers from playing. *)
  S.add_route_handler
    ~meth:`GET
    server
    S.Route.(exact "robots.txt" @/ return)
    (fun _req ->
      S.Response.make_string (Ok "User-agent: *\nDisallow: /click/\nDisallow: /flag/\n"));
  S.add_route_handler
    ~meth:`GET
    server
    S.Route.(exact "healthz" @/ return)
    (fun _req -> S.Response.make_string (Ok "ok"));
  Printf.printf
    "minesweeper listening on http://%s:%d (profile=%s, state=%s)\n%!"
    (S.addr server)
    (S.port server)
    profile_url
    state_file;
  match S.run server with
  | Ok () -> ()
  | Error e -> raise e
;;
