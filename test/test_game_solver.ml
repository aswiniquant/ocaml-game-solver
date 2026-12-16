open Core
open Puzzles

let assert_close ~eps ~label expected actual =
  if Float.is_nan actual || Float.abs (expected -. actual) > eps then
    failwith
      (Printf.sprintf "%s: expected %.12g, got %.12g (diff=%.3e > %.3e)"
         label expected actual (Float.abs (expected -. actual)) eps)

let test_matrix_game () =
  (* Pure saddle point: [[3, 2], [1, 0]] -> (row 0, col 1), value 2.0 *)
  let pure_m = [| [| 3.0; 2.0 |]; [| 1.0; 0.0 |] |] in
  let pure_sol = Matrix_game.solve_2x2 pure_m in
  assert_close ~eps:1e-13 ~label:"pure saddle value" 2.0 pure_sol.value;
  assert_close ~eps:1e-13 ~label:"pure saddle exploitability" 0.0
    pure_sol.max_exploitability;

  (* Matching pennies: [[1, -1], [-1, 1]] -> (0.5, 0.5), value 0.0 *)
  let mp = [| [| 1.0; -1.0 |]; [| -1.0; 1.0 |] |] in
  let mp_sol = Matrix_game.solve_2x2 mp in
  assert_close ~eps:1e-13 ~label:"matching pennies value" 0.0 mp_sol.value;
  assert_close ~eps:1e-13 ~label:"matching pennies row p" 0.5
    mp_sol.row_strategy.probs.(0);
  assert_close ~eps:1e-13 ~label:"matching pennies col q" 0.5
    mp_sol.col_strategy.probs.(0);
  assert_close ~eps:1e-13 ~label:"matching pennies exploitability" 0.0
    mp_sol.max_exploitability

let test_robot_baseball_exact_and_invariants () =
  let test_ps = [ 0.05; 0.15; 0.22697323; 0.4; 0.75 ] in
  List.iter
    (fun p ->
      let sol = Robot_baseball.solve_for_p p in
      (* Closed-form boundary check at (3, 2): V(3,2) = x1*(3,2) = 4p / (1 + 4p) *)
      let expected_3_2 = (4.0 *. p) /. (1.0 +. (4.0 *. p)) in
      let st_3_2 =
        List.find
          (fun (s : Robot_baseball.state_solution) ->
            s.count.balls = 3 && s.count.strikes = 2)
          sol.states
      in
      assert_close ~eps:1e-13 ~label:"V(3,2) closed form" expected_3_2
        st_3_2.expected_runs;
      assert_close ~eps:1e-13 ~label:"x1*(3,2) closed form" expected_3_2
        st_3_2.wait_prob;
      assert_close ~eps:1e-13 ~label:"Q(3,2) boundary" 1.0 st_3_2.reach_3_2_prob;

      (* Exploitability and probability bounds across all 12 states *)
      List.iter
        (fun (st : Robot_baseball.state_solution) ->
          if st.max_exploitability > 1e-12 then
            failwith
              (Printf.sprintf "exploitability too high at (%d,%d): %.3e"
                 st.count.balls st.count.strikes st.max_exploitability);
          if st.wait_prob < 0.0 || st.wait_prob > 1.0 then
            failwith "wait_prob out of [0,1]";
          if st.reach_3_2_prob < 0.0 || st.reach_3_2_prob > 1.0 then
            failwith "reach_3_2_prob out of [0,1]")
        sol.states)
    test_ps;

  (* Boundary endpoints p = 0 and p = 1 *)
  let sol0 = Robot_baseball.solve_for_p 0.0 in
  assert_close ~eps:1e-13 ~label:"V(0,0; p=0)" 0.0 sol0.root_expected_runs;
  let sol1 = Robot_baseball.solve_for_p 1.0 in
  if sol1.root_expected_runs <= 0.0 || sol1.root_expected_runs >= 4.0 then
    failwith "unexpected V(0,0; p=1) range";

  (* Optimize q(p) = Q(0, 0; p) *)
  let opt = Robot_baseball.optimize_full_count_p ~samples:500 () in
  if opt.best_p <= 0.1 || opt.best_p >= 0.4 then
    failwith (Printf.sprintf "unexpected optimal p*: %.6f" opt.best_p);
  if opt.max_reach_3_2_prob <= 0.25 || opt.max_reach_3_2_prob >= 0.35 then
    failwith (Printf.sprintf "unexpected max q(p*): %.6f" opt.max_reach_3_2_prob);

  (* Independent Monte Carlo verification at p* *)
  let trials = 60_000 in
  let mc_v =
    Monte_carlo.estimate ~seed:2025 ~trials ~initial_state:()
      ~step_episode:(fun rng () ->
        fst (Robot_baseball.simulate_plate_appearance rng opt.best_p))
  in
  let mc_q =
    Monte_carlo.estimate ~seed:2026 ~trials ~initial_state:()
      ~step_episode:(fun rng () ->
        if snd (Robot_baseball.simulate_plate_appearance rng opt.best_p) then 1.0
        else 0.0)
  in
  let tol_v = 3.5 *. mc_v.std_error in
  let tol_q = 3.5 *. mc_q.std_error in
  assert_close ~eps:tol_v ~label:"MC vs exact V(0,0; p*)"
    opt.expected_runs_at_best_p mc_v.mean;
  assert_close ~eps:tol_q ~label:"MC vs exact Q(0,0; p*)"
    opt.max_reach_3_2_prob mc_q.mean


let test_robot_javelin () =
  let sym = Robot_javelin.solve_symmetric () in
  let phi = (sqrt 5.0 -. 1.0) /. 2.0 in
  assert_close ~eps:1e-8 ~label:"javelin golden cutoff" phi sym.threshold;
  assert_close ~eps:1e-6 ~label:"javelin symmetric win prob" 0.5
    sym.quadrature_win_prob;

  let mc_sym =
    Monte_carlo.estimate ~seed:122025 ~trials:50_000 ~initial_state:()
      ~step_episode:(fun rng () ->
        Robot_javelin.simulate_symmetric_match rng sym.threshold)
  in
  assert_close ~eps:(3.5 *. mc_sym.std_error)
    ~label:"MC vs exact javelin sym win prob" 0.5 mc_sym.mean;

  let leak = Robot_javelin.solve_with_leak ~leak_threshold:phi () in
  if leak.defender_win_prob >= 0.5 then
    failwith
      (Printf.sprintf "leakage should reduce defender win prob below 0.5, got %.6f"
         leak.defender_win_prob);
  if leak.defender_win_prob <= 0.4 then
    failwith
      (Printf.sprintf "unexpectedly low defender win prob: %.6f"
         leak.defender_win_prob);

  let mc_leak =
    Monte_carlo.estimate ~seed:122026 ~trials:20_000 ~initial_state:()
      ~step_episode:(fun rng () ->
        let x1 = Random.State.float rng 1.0 in
        let f1 =
          if x1 < leak.defender_optimal_threshold then
            Random.State.float rng 1.0
          else x1
        in
        let k2 =
          if x1 < leak.leak_threshold then leak.exploiter_keep_below_d
          else leak.exploiter_keep_at_or_above_d
        in
        let x2 = Random.State.float rng 1.0 in
        let f2 = if x2 < k2 then Random.State.float rng 1.0 else x2 in
        if f1 > f2 then 1.0 else 0.0)
  in
  assert_close ~eps:(3.5 *. mc_leak.std_error)
    ~label:"MC vs quadrature javelin leaked win prob" leak.defender_win_prob
    mc_leak.mean

let () =
  test_matrix_game ();
  test_robot_baseball_exact_and_invariants ();
  test_robot_javelin ();
  print_endline "All game solver tests passed."

let test_swimming_trials () =
  let n8, s8 = Robot_swimming_trials.find_smallest_n_above (1.0 /. 3.0) in
  if n8 <> 8 then
    failwith "swimming trials smallest N above 1/3 should be 8";
  if abs_float (s8.uncovered_win_prob -. 0.334578) > 1e-6 then
    failwith "swimming trials p* at N=8 mismatch";
  let ie8 = Robot_swimming_trials.inclusion_exclusion_uncovered_prob 8 in
  if abs_float (s8.uncovered_win_prob -. ie8) > 1e-12 then
    failwith "swimming trials DP vs inclusion-exclusion N=8 mismatch";
  let mc8 =
    Monte_carlo.estimate ~seed:122026 ~trials:30_000 ~initial_state:()
      ~step_episode:(fun rng () ->
        Robot_swimming_trials.simulate_trial rng ~n_races:8)
  in
  let se = sqrt (mc8.mean *. (1.0 -. mc8.mean) /. 30_000.0) in
  let tol_mc = max 0.015 (4.0 *. se) in
  if abs_float (mc8.mean -. s8.uncovered_win_prob) > tol_mc then
    failwith "swimming trials MC agrees with DP"
;;

let test_hooks_11 () =
  let sol11 = Hooks_11.solve_hooks 11 in
  if not sol11.valid_partition then
    failwith "hooks_11 should form a valid partition of 11x11";
  if sol11.regions_found <> 11 then
    failwith "hooks_11 should have 11 hook regions";
  if sol11.total_cells_covered <> 121 then
    failwith "hooks_11 should cover 121 cells"
;;

let () =
  test_swimming_trials ();
  test_hooks_11 ()
