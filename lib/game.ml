let rows = 6
let cols = 6
let n_mines = 5
let restart_cooldown_s = 0.0

type cell =
  { mutable mine : bool
  ; mutable revealed : bool
  ; mutable flagged : bool
  }

type status =
  | Active
  | Won
  | Lost

type t =
  { mutable grid : cell array array
  ; mutable status : status
  ; mutable started_at : float
  ; mutable finished_at : float
  ; mutable wins : int
  ; mutable losses : int
  ; state_file : string
  ; mutex : Mutex.t
  }

let now () = Unix.gettimeofday ()

(* Mines are placed on the first click; see [place_mines]. *)
let fresh_grid () =
  Array.init rows (fun _ ->
    Array.init cols (fun _ -> { mine = false; revealed = false; flagged = false }))
;;

let fresh_with_stats state_file ~wins ~losses =
  { grid = fresh_grid ()
  ; status = Active
  ; started_at = now ()
  ; finished_at = 0.0
  ; wins
  ; losses
  ; state_file
  ; mutex = Mutex.create ()
  }
;;

let fresh state_file = fresh_with_stats state_file ~wins:0 ~losses:0

(* State file format:

     minesweeper 1
     status active
     started_at 1715000000.5
     finished_at 0
     wins 3
     losses 4
     ..*...
     (one line per row)

   Cells: [.] covered, [*] covered mine, [f]/[F] flagged (mine), [o] revealed,
   [X] the exploded mine. *)
let header = "minesweeper 1"

let char_of_cell c =
  match c.mine, c.revealed, c.flagged with
  | false, false, false -> '.'
  | true, false, false -> '*'
  | false, false, true -> 'f'
  | true, false, true -> 'F'
  | false, true, _ -> 'o'
  | true, true, _ -> 'X'
;;

let cell_of_char = function
  | '.' -> { mine = false; revealed = false; flagged = false }
  | '*' -> { mine = true; revealed = false; flagged = false }
  | 'f' -> { mine = false; revealed = false; flagged = true }
  | 'F' -> { mine = true; revealed = false; flagged = true }
  | 'o' -> { mine = false; revealed = true; flagged = false }
  | 'X' -> { mine = true; revealed = true; flagged = false }
  | ch -> failwith (Printf.sprintf "bad cell %C" ch)
;;

let string_of_status = function
  | Active -> "active"
  | Won -> "won"
  | Lost -> "lost"
;;

let status_of_string = function
  | "active" -> Active
  | "won" -> Won
  | "lost" -> Lost
  | s -> failwith ("bad status " ^ s)
;;

let serialize t =
  let b = Buffer.create 256 in
  Printf.bprintf b "%s\n" header;
  Printf.bprintf b "status %s\n" (string_of_status t.status);
  Printf.bprintf b "started_at %.17g\n" t.started_at;
  Printf.bprintf b "finished_at %.17g\n" t.finished_at;
  Printf.bprintf b "wins %d\nlosses %d\n" t.wins t.losses;
  Array.iter
    (fun row ->
       Array.iter (fun c -> Buffer.add_char b (char_of_cell c)) row;
       Buffer.add_char b '\n')
    t.grid;
  Buffer.contents b
;;

let parse_grid lines =
  if List.length lines <> rows
     || List.exists (fun l -> String.length l <> cols) lines
  then None
  else
    Some
      (Array.of_list
         (List.map (fun l -> Array.init cols (fun c -> cell_of_char l.[c])) lines))
;;

(* A grid that doesn't match the current board size (e.g. after changing
   [rows]) starts a new game but keeps the stats. *)
let deserialize state_file s =
  let field name line =
    match String.split_on_char ' ' line with
    | [ k; v ] when k = name -> v
    | _ -> failwith ("expected " ^ name ^ ", got " ^ line)
  in
  match String.split_on_char '\n' (String.trim s) with
  | h :: status :: started_at :: finished_at :: wins :: losses :: grid when h = header ->
    let wins = int_of_string (field "wins" wins)
    and losses = int_of_string (field "losses" losses) in
    (match parse_grid grid with
     | None -> fresh_with_stats state_file ~wins ~losses
     | Some grid ->
       { grid
       ; status = status_of_string (field "status" status)
       ; started_at = float_of_string (field "started_at" started_at)
       ; finished_at = float_of_string (field "finished_at" finished_at)
       ; wins
       ; losses
       ; state_file
       ; mutex = Mutex.create ()
       })
  | _ -> failwith "not a minesweeper state file"
;;

(* Reads the Marshal format used before the text one, so the live stats
   survive the switch. Remove once the deployed state file has been
   rewritten (any move does that). *)
module Legacy = struct
  type persisted =
    { p_version : int
    ; p_grid : cell array array
    ; p_status : status
    ; p_started_at : float
    ; p_finished_at : float
    ; p_wins : int
    ; p_losses : int
    }

  let load state_file s =
    let p : persisted = Marshal.from_string s 0 in
    if p.p_version <> 3 then failwith "unknown legacy version";
    Array.iter
      (Array.iter (fun c -> if c.revealed && c.flagged then c.flagged <- false))
      p.p_grid;
    { grid = p.p_grid
    ; status = p.p_status
    ; started_at = p.p_started_at
    ; finished_at = p.p_finished_at
    ; wins = p.p_wins
    ; losses = p.p_losses
    ; state_file
    ; mutex = Mutex.create ()
    }
  ;;
end

(* Caller holds the mutex. The fsync makes the rename crash-safe; without it
   a power loss can leave an empty file, which loads as a fresh game and
   wipes the win/loss counts. *)
let save_locked t =
  let tmp = t.state_file ^ ".tmp" in
  let oc = open_out_bin tmp in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () ->
       output_string oc (serialize t);
       flush oc;
       Unix.fsync (Unix.descr_of_out_channel oc));
  Sys.rename tmp t.state_file
;;

let load_or_fresh state_file =
  if not (Sys.file_exists state_file)
  then fresh state_file
  else (
    try
      let s = In_channel.with_open_bin state_file In_channel.input_all in
      if String.starts_with ~prefix:header s
      then deserialize state_file s
      else Legacy.load state_file s
    with
    | e ->
      Printf.eprintf
        "failed to load state from %s: %s; starting fresh\n%!"
        state_file
        (Printexc.to_string e);
      fresh state_file)
;;

let in_bounds r c = r >= 0 && r < rows && c >= 0 && c < cols

let count_adjacent_mines g r c =
  let n = ref 0 in
  for dr = -1 to 1 do
    for dc = -1 to 1 do
      if not (dr = 0 && dc = 0)
      then (
        let nr = r + dr
        and nc = c + dc in
        if in_bounds nr nc && g.(nr).(nc).mine then incr n)
    done
  done;
  !n
;;

let flood_fill g r c =
  let q = Queue.create () in
  Queue.add (r, c) q;
  while not (Queue.is_empty q) do
    let r, c = Queue.pop q in
    if in_bounds r c && (not g.(r).(c).revealed) && not g.(r).(c).mine
    then (
      g.(r).(c).revealed <- true;
      g.(r).(c).flagged <- false;
      if count_adjacent_mines g r c = 0
      then
        for dr = -1 to 1 do
          for dc = -1 to 1 do
            if not (dr = 0 && dc = 0) then Queue.add (r + dr, c + dc) q
          done
        done)
  done
;;

let all_safe_revealed g =
  let result = ref true in
  Array.iter
    (fun row ->
       Array.iter
         (fun cell -> if (not cell.mine) && not cell.revealed then result := false)
         row)
    g;
  !result
;;

let has_mines g = Array.exists (Array.exists (fun c -> c.mine)) g

(* Keeps the 3x3 around the first click clear so it always opens an area. *)
let place_mines g r c =
  let near r' c' = abs (r' - r) <= 1 && abs (c' - c) <= 1 in
  let free = ref [] in
  for r' = 0 to rows - 1 do
    for c' = 0 to cols - 1 do
      if not (near r' c') then free := (r', c') :: !free
    done
  done;
  let free = Array.of_list !free in
  for i = 0 to n_mines - 1 do
    let j = i + Random.int (Array.length free - i) in
    let r', c' = free.(j) in
    free.(j) <- free.(i);
    g.(r').(c').mine <- true
  done
;;

type click_outcome =
  | Click_hit_mine
  | Click_won
  | Click_revealed
  | Click_noop_revealed
  | Click_noop_flagged
  | Click_noop_inactive
  | Click_noop_bounds

type flag_outcome =
  | Flag_on
  | Flag_off
  | Flag_noop_revealed
  | Flag_noop_cap
  | Flag_noop_inactive
  | Flag_noop_bounds

let string_of_click_outcome = function
  | Click_hit_mine -> "hit_mine"
  | Click_won -> "won"
  | Click_revealed -> "revealed"
  | Click_noop_revealed -> "noop_revealed"
  | Click_noop_flagged -> "noop_flagged"
  | Click_noop_inactive -> "noop_inactive"
  | Click_noop_bounds -> "noop_bounds"
;;

let string_of_flag_outcome = function
  | Flag_on -> "flag_on"
  | Flag_off -> "flag_off"
  | Flag_noop_revealed -> "noop_revealed"
  | Flag_noop_cap -> "noop_cap"
  | Flag_noop_inactive -> "noop_inactive"
  | Flag_noop_bounds -> "noop_bounds"
;;

(* Caller holds the mutex. Returns whether a restart was performed. *)
let maybe_restart_locked t =
  match t.status with
  | Active -> false
  | Won | Lost ->
    if now () -. t.finished_at > restart_cooldown_s
    then (
      t.grid <- fresh_grid ();
      t.status <- Active;
      t.started_at <- now ();
      t.finished_at <- 0.0;
      save_locked t;
      true)
    else false
;;

(* Caller holds the mutex. *)
let click_locked t r c =
  if t.status <> Active
  then Click_noop_inactive
  else if not (in_bounds r c)
  then Click_noop_bounds
  else (
    let cell = t.grid.(r).(c) in
    if cell.revealed
    then Click_noop_revealed
    else if cell.flagged
    then Click_noop_flagged
    else (
      if not (has_mines t.grid) then place_mines t.grid r c;
      if cell.mine
      then (
        cell.revealed <- true;
        t.status <- Lost;
        t.finished_at <- now ();
        t.losses <- t.losses + 1;
        save_locked t;
        Click_hit_mine)
    else (
      flood_fill t.grid r c;
      let won = all_safe_revealed t.grid in
      if won
      then (
        t.status <- Won;
        t.finished_at <- now ();
        t.wins <- t.wins + 1);
      save_locked t;
      if won then Click_won else Click_revealed)))
;;

let count_flags g =
  let n = ref 0 in
  Array.iter (fun row -> Array.iter (fun c -> if c.flagged then incr n) row) g;
  !n
;;

(* Caller holds the mutex. Toggle flag on a covered cell. *)
let flag_locked t r c =
  if t.status <> Active
  then Flag_noop_inactive
  else if not (in_bounds r c)
  then Flag_noop_bounds
  else (
    let cell = t.grid.(r).(c) in
    if cell.revealed
    then Flag_noop_revealed
    else if (not cell.flagged) && count_flags t.grid >= n_mines
    then Flag_noop_cap
    else (
      cell.flagged <- not cell.flagged;
      save_locked t;
      if cell.flagged then Flag_on else Flag_off))
;;

let with_lock t f =
  Mutex.lock t.mutex;
  Fun.protect ~finally:(fun () -> Mutex.unlock t.mutex) f
;;

let click t r c =
  with_lock t (fun () ->
    let restarted = maybe_restart_locked t in
    let outcome = click_locked t r c in
    restarted, outcome)
;;

let flag t r c =
  with_lock t (fun () ->
    let restarted = maybe_restart_locked t in
    let outcome = flag_locked t r c in
    restarted, outcome)
;;

let sprite_for t r c =
  let cell = t.grid.(r).(c) in
  let n () = string_of_int (count_adjacent_mines t.grid r c) in
  match t.status with
  | Active -> if cell.revealed then n () else if cell.flagged then "flag" else "covered"
  | Lost ->
    if cell.revealed && cell.mine
    then "mine_exploded"
    else if cell.revealed
    then n ()
    else if cell.flagged
    then "flag"
    else if cell.mine
    then "mine"
    else "covered"
  | Won -> if cell.mine then "flag" else n ()
;;
