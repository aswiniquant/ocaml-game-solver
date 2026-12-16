(** Robot Baseball (October 2025) zero-sum stochastic DAG solver. *)

type count = {
  balls : int;
  strikes : int;
}

type state_solution = {
  count : count;
  expected_runs : float;     (** V(b, s; p) *)
  reach_3_2_prob : float;    (** Q(b, s; p) under V-optimal mixed strategies *)
  wait_prob : float;         (** x_1^*(b, s; p) = y_1^*(b, s; p) *)
  max_exploitability : float;
}

type pa_solution = {
  p : float;
  root_expected_runs : float;     (** V(0, 0; p) *)
  root_reach_3_2_prob : float;    (** q(p) = Q(0, 0; p) *)
  states : state_solution list;
}

type optimal_p_summary = {
  best_p : float;
  max_reach_3_2_prob : float;
  expected_runs_at_best_p : float;
}

(** Solve all reachable non-terminal states for a fixed home-run prob [p] in [0, 1]. *)
val solve_for_p : float -> pa_solution

(** Find p in [0, 1] maximizing q(p) = Q(0, 0; p) via dense scan + refinement. *)
val optimize_full_count_p : ?samples:int -> unit -> optimal_p_summary

(** Simulate a single plate appearance from (0, 0) using equilibrium strategies for [p].
    Returns (runs_scored, reached_3_2). *)
val simulate_plate_appearance : Random.State.t -> float -> float * bool
