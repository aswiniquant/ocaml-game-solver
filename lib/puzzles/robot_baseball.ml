open Core

type count = {
  balls : int;
  strikes : int;
}

type state_solution = {
  count : count;
  expected_runs : float;
  reach_3_2_prob : float;
  wait_prob : float;
  max_exploitability : float;
}

type pa_solution = {
  p : float;
  root_expected_runs : float;
  root_reach_3_2_prob : float;
  states : state_solution list;
}

type optimal_p_summary = {
  best_p : float;
  max_reach_3_2_prob : float;
  expected_runs_at_best_p : float;
}

module Count_state = struct
  type t = count
  let compare a b =
    let c = Int.compare a.balls b.balls in
    if c <> 0 then c else Int.compare a.strikes b.strikes
  let hash (c : count) = Hashtbl.hash (c.balls, c.strikes)
end

module Dag_solver = Bellman_solver.Make (Count_state)

let check_p p =
  if Float.is_nan p || p < 0.0 || p > 1.0 then
    invalid_arg "Robot_baseball: p must lie in [0.0, 1.0]"

(* All 12 non-terminal counts ordered in reverse topological order:
   b + s from 5 down to 0 so downstream counts are solved first. *)
let non_terminal_counts () : count list =
  let acc = ref [] in
  for sum = 5 downto 0 do
    for b = 3 downto 0 do
      let s = sum - b in
      if s >= 0 && s <= 2 then
        acc := { balls = b; strikes = s } :: !acc
    done
  done;
  List.rev !acc

let v_after_ball v_tbl c =
  if c.balls + 1 = 4 then 1.0
  else Hashtbl.find v_tbl { balls = c.balls + 1; strikes = c.strikes }

let v_after_strike v_tbl c =
  if c.strikes + 1 = 3 then 0.0
  else Hashtbl.find v_tbl { balls = c.balls; strikes = c.strikes + 1 }

let solve_for_p (p : float) : pa_solution =
  check_p p;
  let ordered = non_terminal_counts () in
  let v_tbl, pol_tbl =
    Dag_solver.solve_dag ~ordered_states:ordered ~eval_state:(fun c v_map ->
        let b_val = v_after_ball v_map c in
        let s_val = v_after_strike v_map c in
        let hr_val = (4.0 *. p) +. ((1.0 -. p) *. s_val) in
        (* Rows: Wait, Swing; Cols: Ball, Strike *)
        let matrix =
          [|
            [| b_val; s_val |];
            [| s_val; hr_val |];
          |]
        in
        let saddle = Matrix_game.solve_2x2 matrix in
        {
          value = saddle.value;
          policy = (saddle.row_strategy.probs.(0), saddle.max_exploitability);
        })
  in
  (* Second backward pass: induced probability Q(b, s; p) of reaching (3, 2)
     under equilibrium strategies (x1 = y1 = wait_prob). *)
  let q_tbl : (count, float) Hashtbl.t = Hashtbl.create 16 in
  let q_after_ball c =
    if c.balls + 1 = 4 then 0.0
    else Hashtbl.find q_tbl { balls = c.balls + 1; strikes = c.strikes }
  in
  let q_after_strike c =
    if c.strikes + 1 = 3 then 0.0
    else Hashtbl.find q_tbl { balls = c.balls; strikes = c.strikes + 1 }
  in
  List.iter
    (fun c ->
      if c.balls = 3 && c.strikes = 2 then
        Hashtbl.replace q_tbl c 1.0
      else
        let x1, _ = Hashtbl.find pol_tbl c in
        let y1 = x1 in
        let p_ball = x1 *. y1 in
        let p_hr_end = (1.0 -. x1) *. (1.0 -. y1) *. p in
        let p_strike = max 0.0 (1.0 -. p_ball -. p_hr_end) in
        let q_val = (p_ball *. q_after_ball c) +. (p_strike *. q_after_strike c) in
        Hashtbl.replace q_tbl c q_val)
    ordered;
  let states =
    List.map
      (fun c ->
        let wait_prob, max_exploitability = Hashtbl.find pol_tbl c in
        {
          count = c;
          expected_runs = Hashtbl.find v_tbl c;
          reach_3_2_prob = Hashtbl.find q_tbl c;
          wait_prob;
          max_exploitability;
        })
      ordered
  in
  let root = { balls = 0; strikes = 0 } in
  {
    p;
    root_expected_runs = Hashtbl.find v_tbl root;
    root_reach_3_2_prob = Hashtbl.find q_tbl root;
    states;
  }

let optimize_full_count_p ?(samples = 1000) () : optimal_p_summary =
  if samples < 4 then
    invalid_arg "Robot_baseball.optimize_full_count_p: samples must be >= 4";
  let eval_at x =
    let sol = solve_for_p x in
    (sol.root_reach_3_2_prob, sol.root_expected_runs)
  in
  let best_p = ref 0.0 in
  let best_q = ref neg_infinity in
  let best_v = ref 0.0 in
  for i = 0 to samples do
    let x = float_of_int i /. float_of_int samples in
    let q_val, v_val = eval_at x in
    if q_val > !best_q then (
      best_p := x;
      best_q := q_val;
      best_v := v_val)
  done;
  (* Local golden-section refinement around best_p *)
  let step = 1.0 /. float_of_int samples in
  let a = ref (max 0.0 (!best_p -. step)) in
  let b = ref (min 1.0 (!best_p +. step)) in
  let inv_phi = (sqrt 5.0 -. 1.0) /. 2.0 in
  let c = ref (!b -. (inv_phi *. (!b -. !a))) in
  let d = ref (!a +. (inv_phi *. (!b -. !a))) in
  let fc = ref (fst (eval_at !c)) in
  let fd = ref (fst (eval_at !d)) in
  for _ = 1 to 80 do
    if !fc > !fd then (
      b := !d;
      d := !c;
      fd := !fc;
      c := !b -. (inv_phi *. (!b -. !a));
      fc := fst (eval_at !c))
    else (
      a := !c;
      c := !d;
      fc := !fd;
      d := !a +. (inv_phi *. (!b -. !a));
      fd := fst (eval_at !d))
  done;
  let mid = 0.5 *. (!a +. !b) in
  let q_mid, v_mid = eval_at mid in
  if q_mid > !best_q then (
    best_p := mid;
    best_q := q_mid;
    best_v := v_mid);
  {
    best_p = !best_p;
    max_reach_3_2_prob = !best_q;
    expected_runs_at_best_p = !best_v;
  }

let simulate_plate_appearance (rng : Random.State.t) (p : float) : float * bool =
  check_p p;
  let sol = solve_for_p p in
  let pol_map : (count, float) Hashtbl.t = Hashtbl.create 16 in
  List.iter (fun st -> Hashtbl.replace pol_map st.count st.wait_prob) sol.states;
  let rec loop b s reached_3_2 =
    let reached = reached_3_2 || (b = 3 && s = 2) in
    if b = 4 then (1.0, reached)
    else if s = 3 then (0.0, reached)
    else
      let x1 = Hashtbl.find pol_map { balls = b; strikes = s } in
      let y1 = x1 in
      let wait = Random.State.float rng 1.0 < x1 in
      let ball = Random.State.float rng 1.0 < y1 in
      match (wait, ball) with
      | true, true -> loop (b + 1) s reached
      | true, false -> loop b (s + 1) reached
      | false, true -> loop b (s + 1) reached
      | false, false ->
          if Random.State.float rng 1.0 < p then (4.0, reached)
          else loop b (s + 1) reached
  in
  loop 0 0 false
