open Core
open Puzzles

type output_format =
  | Text
  | Json

type config = {
  puzzle : string;
  p_opt : float option;
  mc_trials : int;
  seed : int;
  format : output_format;
}

let usage () =
  prerr_endline
    "Usage: ocaml-game-solver [--puzzle robot-baseball|robot-javelin] [--p FLOAT] \
     [--mc-trials INT] [--seed INT] [--format text|json]";
  exit 2

let parse_args () =
  let puzzle = ref "robot-baseball" in
  let p_opt = ref None in
  let mc_trials = ref 50_000 in
  let seed = ref 42 in
  let format = ref Text in
  let args = Array.to_list Sys.argv |> List.tl in
  let rec loop = function
    | [] -> ()
    | "--puzzle" :: v :: rest ->
        puzzle := v;
        loop rest
    | "--p" :: v :: rest ->
        let x =
          try float_of_string v
          with Failure _ ->
            prerr_endline ("Error: invalid --p value: " ^ v);
            exit 2
        in
        if Float.is_nan x || x < 0.0 || x > 1.0 then (
          prerr_endline "Error: --p must be in [0.0, 1.0]";
          exit 2);
        p_opt := Some x;
        loop rest
    | "--mc-trials" :: v :: rest ->
        let n =
          try int_of_string v
          with Failure _ ->
            prerr_endline ("Error: invalid --mc-trials value: " ^ v);
            exit 2
        in
        if n <= 0 then (
          prerr_endline "Error: --mc-trials must be positive";
          exit 2);
        mc_trials := n;
        loop rest
    | "--seed" :: v :: rest ->
        let s =
          try int_of_string v
          with Failure _ ->
            prerr_endline ("Error: invalid --seed value: " ^ v);
            exit 2
        in
        seed := s;
        loop rest
    | "--format" :: "text" :: rest ->
        format := Text;
        loop rest
    | "--format" :: "json" :: rest ->
        format := Json;
        loop rest
    | "--help" :: _ | "-h" :: _ ->
        print_endline
          "ocaml-game-solver [--puzzle robot-baseball|robot-javelin] [--p FLOAT] \
           [--mc-trials INT] [--seed INT] [--format text|json]";
        exit 0
    | flag :: _ ->
        prerr_endline ("Error: unknown or incomplete argument: " ^ flag);
        usage ()
  in
  loop args;
  {
    puzzle = !puzzle;
    p_opt = !p_opt;
    mc_trials = !mc_trials;
    seed = !seed;
    format = !format;
  }

let run_robot_baseball cfg =
  let opt = Robot_baseball.optimize_full_count_p ~samples:1000 () in
  let target_p =
    match cfg.p_opt with
    | Some p -> p
    | None -> opt.best_p
  in
  let sol = Robot_baseball.solve_for_p target_p in
  let mc_runs =
    Monte_carlo.estimate ~seed:cfg.seed ~trials:cfg.mc_trials ~initial_state:()
      ~step_episode:(fun rng () ->
        fst (Robot_baseball.simulate_plate_appearance rng target_p))
  in
  let mc_q =
    Monte_carlo.estimate ~seed:(cfg.seed + 1) ~trials:cfg.mc_trials
      ~initial_state:() ~step_episode:(fun rng () ->
        if snd (Robot_baseball.simulate_plate_appearance rng target_p) then 1.0
        else 0.0)
  in
  match cfg.format with
  | Text ->
      Printf.printf "=== Robot Baseball (Oct 2025) ===\n";
      Printf.printf "Optimal p* maximizing q(p): %.10f\n" opt.best_p;
      Printf.printf "Max full-count prob q(p*):  %.10f\n" opt.max_reach_3_2_prob;
      Printf.printf "Evaluated p:                %.10f\n" sol.p;
      Printf.printf "Exact V(0,0; p):            %.10f (MC: %.6f +/- %.6f)\n"
        sol.root_expected_runs mc_runs.mean (1.96 *. mc_runs.std_error);
      Printf.printf "Exact Q(0,0; p):            %.10f (MC: %.6f +/- %.6f)\n\n"
        sol.root_reach_3_2_prob mc_q.mean (1.96 *. mc_q.std_error);
      Printf.printf "Count   V(b,s)       Q(b,s)       x1*=y1*      Exploitability\n";
      List.iter
        (fun (st : Robot_baseball.state_solution) ->
          Printf.printf "(%d,%d)   %.8f   %.8f   %.8f   %.2e\n"
            st.count.balls st.count.strikes st.expected_runs st.reach_3_2_prob
            st.wait_prob st.max_exploitability)
        (List.rev sol.states)
  | Json ->
      Printf.printf
        "{\"puzzle\":\"robot-baseball\",\"best_p\":%.12f,\"max_q\":%.12f,\"evaluated_p\":%.12f,\"v_0_0\":%.12f,\"q_0_0\":%.12f,\"mc_v_mean\":%.12f,\"mc_v_se\":%.12f,\"mc_q_mean\":%.12f,\"mc_q_se\":%.12f}\n"
        opt.best_p opt.max_reach_3_2_prob sol.p sol.root_expected_runs
        sol.root_reach_3_2_prob mc_runs.mean mc_runs.std_error mc_q.mean
        mc_q.std_error

let run_robot_javelin cfg =
  let sym = Robot_javelin.solve_symmetric () in
  let leak_d =
    match cfg.p_opt with
    | Some d -> d
    | None -> sym.threshold
  in
  let leak = Robot_javelin.solve_with_leak ~leak_threshold:leak_d () in
  let mc_sym =
    Monte_carlo.estimate ~seed:cfg.seed ~trials:cfg.mc_trials ~initial_state:()
      ~step_episode:(fun rng () ->
        Robot_javelin.simulate_symmetric_match rng sym.threshold)
  in
  match cfg.format with
  | Text ->
      Printf.printf "=== Robot Javelin (Dec 2025) ===\n";
      Printf.printf "Symmetric cutoff t*:        %.10f\n" sym.threshold;
      Printf.printf "Symmetric win prob (exact): %.10f (quad: %.10f, MC: %.6f +/- %.6f)\n"
        sym.exact_win_prob sym.quadrature_win_prob mc_sym.mean
        (1.96 *. mc_sym.std_error);
      Printf.printf "Leak threshold d:           %.10f\n" leak.leak_threshold;
      Printf.printf "Defender optimal cutoff:    %.10f\n"
        leak.defender_optimal_threshold;
      Printf.printf "Exploiter keep (<d / >=d):  %.6f / %.6f\n"
        leak.exploiter_keep_below_d leak.exploiter_keep_at_or_above_d;
      Printf.printf "Defender win prob (model):  %.10f\n" leak.defender_win_prob
  | Json ->
      Printf.printf
        "{\"puzzle\":\"robot-javelin\",\"sym_cutoff\":%.12f,\"sym_quad_win\":%.12f,\"mc_sym_mean\":%.12f,\"mc_sym_se\":%.12f,\"leak_d\":%.12f,\"def_cutoff\":%.12f,\"def_win\":%.12f}\n"
        sym.threshold sym.quadrature_win_prob mc_sym.mean mc_sym.std_error
        leak.leak_threshold leak.defender_optimal_threshold leak.defender_win_prob

let () =
  let cfg = parse_args () in
  match cfg.puzzle with
  | "robot-baseball" -> run_robot_baseball cfg
  | "robot-javelin" -> run_robot_javelin cfg
  | other ->
      prerr_endline ("Error: unknown puzzle: " ^ other);
      exit 2
