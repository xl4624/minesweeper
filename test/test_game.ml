open Game

let make_game () =
  let state_file = Filename.temp_file "mines_test" ".bin" in
  let grid =
    Array.init rows (fun _ ->
      Array.init cols (fun _ -> { mine = false; revealed = false; flagged = false }))
  in
  { grid
  ; status = Active
  ; started_at = 0.0
  ; finished_at = 0.0
  ; wins = 0
  ; losses = 0
  ; state_file
  ; mutex = Mutex.create ()
  }
;;

let cleanup g =
  (try Sys.remove g.state_file with _ -> ());
  try Sys.remove (g.state_file ^ ".tmp") with _ -> ()
;;

let with_game f =
  let g = make_game () in
  Fun.protect ~finally:(fun () -> cleanup g) (fun () -> f g)
;;

let place_mines g positions =
  List.iter (fun (r, c) -> g.grid.(r).(c).mine <- true) positions
;;

let test_in_bounds () =
  assert (in_bounds 0 0);
  assert (in_bounds (rows - 1) (cols - 1));
  assert (not (in_bounds (-1) 0));
  assert (not (in_bounds 0 (-1)));
  assert (not (in_bounds rows 0));
  assert (not (in_bounds 0 cols))
;;

let test_count_adjacent_mines () =
  with_game (fun g ->
    place_mines g [ 0, 0; 0, 1; 1, 0 ];
    assert (count_adjacent_mines g.grid 1 1 = 3);
    assert (count_adjacent_mines g.grid 0 2 = 1);
    assert (count_adjacent_mines g.grid 2 1 = 1);
    assert (count_adjacent_mines g.grid 2 2 = 0);
    (* A cell does not count itself - mine at (0,0) sees only (0,1) and (1,0). *)
    assert (count_adjacent_mines g.grid 0 0 = 2);
    assert (count_adjacent_mines g.grid (rows - 1) (cols - 1) = 0))
;;

let count_mines g =
  Array.fold_left
    (fun n row -> Array.fold_left (fun n c -> if c.mine then n + 1 else n) n row)
    0
    g.grid
;;

let test_first_click_opens_area () =
  for _ = 1 to 50 do
    with_game (fun g ->
      let _, outcome = click g 2 3 in
      assert (outcome = Click_revealed || outcome = Click_won);
      assert (count_mines g = n_mines);
      assert (count_adjacent_mines g.grid 2 3 = 0);
      for r = 1 to 3 do
        for c = 2 to 4 do
          assert g.grid.(r).(c).revealed
        done
      done)
  done
;;

let test_clicking_mine_loses () =
  with_game (fun g ->
    (* Pack mines near (0,0) so we can reveal a single boundary cell without
       triggering a flood-fill that wins the game. *)
    place_mines g [ 0, 0; 1, 1; 2, 2 ];
    (* (1,2) has neighbor (1,1) and (2,2) and (0,1)... let's pick a single-count cell.
       (3,3) borders only (2,2) - count 1, single reveal. *)
    let _ = click g 3 3 in
    let _, outcome = click g 0 0 in
    assert (outcome = Click_hit_mine);
    assert (g.status = Lost);
    assert (g.losses = 1);
    assert g.grid.(0).(0).revealed)
;;

let test_flag_toggle () =
  with_game (fun g ->
    let _, on = flag g 2 2 in
    assert (on = Flag_on);
    assert g.grid.(2).(2).flagged;
    let _, off = flag g 2 2 in
    assert (off = Flag_off);
    assert (not g.grid.(2).(2).flagged))
;;

let test_flag_cap () =
  with_game (fun g ->
    for i = 0 to n_mines - 1 do
      let r = i / cols
      and c = i mod cols in
      let _, outcome = flag g r c in
      assert (outcome = Flag_on)
    done;
    let r = n_mines / cols
    and c = n_mines mod cols in
    let _, outcome = flag g r c in
    assert (outcome = Flag_noop_cap);
    (* Toggling an existing flag off is still allowed past the cap. *)
    let _, outcome = flag g 0 0 in
    assert (outcome = Flag_off))
;;

let test_cant_flag_revealed () =
  with_game (fun g ->
    place_mines g [ 0, 0 ];
    (* (1,1) borders the mine - reveal stops at one cell, no flood. *)
    let _ = click g 1 1 in
    assert g.grid.(1).(1).revealed;
    let _, outcome = flag g 1 1 in
    assert (outcome = Flag_noop_revealed))
;;

let test_cant_click_flagged () =
  with_game (fun g ->
    let _ = flag g 2 2 in
    let _, outcome = click g 2 2 in
    assert (outcome = Click_noop_flagged))
;;

let test_flood_fill_reveals_region () =
  with_game (fun g ->
    place_mines g [ 0, 0 ];
    flood_fill g.grid (rows - 1) (cols - 1);
    (* Cells with 0 adjacent mines spread the reveal. *)
    assert g.grid.(rows - 1).(cols - 1).revealed;
    assert g.grid.(2).(2).revealed;
    (* Boundary cells (count > 0) are revealed but don't expand. *)
    assert g.grid.(0).(1).revealed;
    assert g.grid.(1).(0).revealed;
    assert g.grid.(1).(1).revealed;
    (* Mines are never revealed by flood-fill. *)
    assert (not g.grid.(0).(0).revealed))
;;

let test_auto_restart_after_loss () =
  with_game (fun g ->
    (* Pack mines so a non-flooding click is possible. *)
    place_mines g [ 0, 0; 1, 1; 2, 2; 3, 3; 4, 4 ];
    let _ = click g 0 1 in
    let _, outcome = click g 0 0 in
    assert (outcome = Click_hit_mine);
    assert (g.status = Lost);
    let losses_before = g.losses in
    (* Cooldown is 0 - the next click triggers a restart, then performs the
       click on the new fresh grid (with first-click safety). *)
    let restarted, _ = click g 2 5 in
    assert restarted;
    assert (g.losses = losses_before);
    assert (g.status <> Lost))
;;

let test_win_detection_and_sprites () =
  with_game (fun g ->
    (* Pack 5 mines into a corner so revealing every other cell wins. *)
    place_mines g [ 0, 0; 0, 1; 1, 0; 1, 1; 0, 2 ];
    for r = 0 to rows - 1 do
      for c = 0 to cols - 1 do
        if (not g.grid.(r).(c).mine)
           && (not g.grid.(r).(c).revealed)
           && g.status = Active
        then ignore (click g r c)
      done
    done;
    assert (g.status = Won);
    assert (g.wins = 1);
    (* On Won, mines render as flags, not as bombs. *)
    assert (sprite_for g 0 0 = "flag");
    assert (sprite_for g (rows - 1) (cols - 1) <> "covered"))
;;

let test_persistence_round_trip () =
  with_game (fun g1 ->
    place_mines g1 [ 0, 0; 2, 3; 4, 4 ];
    let _ = click g1 (rows - 1) 0 in
    let _ = flag g1 0 0 in
    let _ = flag g1 1 3 in
    let _ = click g1 4 4 in
    g1.wins <- 7;
    with_lock g1 (fun () -> save_locked g1);
    let g2 = load_or_fresh g1.state_file in
    assert (g2.wins = 7);
    assert (g2.losses = g1.losses);
    assert (g2.status = Lost);
    assert (g2.finished_at = g1.finished_at);
    assert (g2.grid = g1.grid))
;;

let test_resized_board_keeps_stats () =
  with_game (fun g ->
    let lines = [ header; "status won"; "started_at 1"; "finished_at 2"; "wins 3"; "losses 4"; "..." ] in
    Out_channel.with_open_bin g.state_file (fun oc ->
      output_string oc (String.concat "\n" lines));
    let g2 = load_or_fresh g.state_file in
    assert (g2.wins = 3);
    assert (g2.losses = 4);
    assert (g2.status = Active);
    assert (count_mines g2 = 0))
;;

let test_legacy_state_file () =
  with_game (fun g ->
    let grid = fresh_grid () in
    grid.(0).(0).mine <- true;
    let p =
      { Legacy.p_version = 3
      ; p_grid = grid
      ; p_status = Active
      ; p_started_at = 1.0
      ; p_finished_at = 0.0
      ; p_wins = 5
      ; p_losses = 6
      }
    in
    Out_channel.with_open_bin g.state_file (fun oc -> Marshal.to_channel oc p []);
    let g2 = load_or_fresh g.state_file in
    assert (g2.wins = 5);
    assert (g2.losses = 6);
    assert g2.grid.(0).(0).mine)
;;

let test_inactive_clicks_and_flags () =
  with_game (fun g ->
    g.status <- Won;
    g.finished_at <- now ();
    (* maybe_restart_locked has 0s cooldown, so a fresh click would restart.
       Test the locked variants directly to verify the inactive guard. *)
    assert (click_locked g 0 0 = Click_noop_inactive);
    assert (flag_locked g 0 0 = Flag_noop_inactive))
;;

let test_out_of_bounds () =
  with_game (fun g ->
    assert (click_locked g (-1) 0 = Click_noop_bounds);
    assert (click_locked g 0 cols = Click_noop_bounds);
    assert (flag_locked g rows 0 = Flag_noop_bounds))
;;

let run name f =
  print_string ("  " ^ name ^ " ... ");
  flush stdout;
  match f () with
  | () -> print_endline "ok"
  | exception e ->
    print_endline ("FAIL: " ^ Printexc.to_string e);
    Printexc.print_backtrace stderr;
    exit 1
;;

let () =
  Printexc.record_backtrace true;
  Random.init 42;
  run "in_bounds" test_in_bounds;
  run "count_adjacent_mines" test_count_adjacent_mines;
  run "first_click_opens_area" test_first_click_opens_area;
  run "clicking_mine_loses" test_clicking_mine_loses;
  run "flag_toggle" test_flag_toggle;
  run "flag_cap" test_flag_cap;
  run "cant_flag_revealed" test_cant_flag_revealed;
  run "cant_click_flagged" test_cant_click_flagged;
  run "flood_fill_reveals_region" test_flood_fill_reveals_region;
  run "auto_restart_after_loss" test_auto_restart_after_loss;
  run "win_detection_and_sprites" test_win_detection_and_sprites;
  run "persistence_round_trip" test_persistence_round_trip;
  run "resized_board_keeps_stats" test_resized_board_keeps_stats;
  run "legacy_state_file" test_legacy_state_file;
  run "inactive_clicks_and_flags" test_inactive_clicks_and_flags;
  run "out_of_bounds" test_out_of_bounds;
  print_endline "All tests passed."
;;
