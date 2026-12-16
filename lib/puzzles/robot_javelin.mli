(** Robot Javelin (December 2025) threshold game & information-leakage solver. *)

type symmetric_equilibrium = {
  threshold : float;         (** Optimal reroll cutoff t* = (sqrt(5) - 1)/2 *)
  exact_win_prob : float;    (** 0.5 by symmetry *)
  quadrature_win_prob : float;
}

type leakage_solution = {
  leak_threshold : float;            (** Threshold d leaked to exploiter *)
  exploiter_keep_below_d : float;    (** Exploiter keep cutoff when opponent < d *)
  exploiter_keep_at_or_above_d : float; (** Exploiter keep cutoff when opponent >= d *)
  defender_optimal_threshold : float; (** Defender cutoff maximizing win prob *)
  defender_win_prob : float;         (** Defender win probability under best response *)
  exact_canonical_win_prob : float;  (** (229 - 60*sqrt(5)) / 192 *)
}

(** Closed-form and numerically verified symmetric Nash equilibrium. *)
val solve_symmetric : unit -> symmetric_equilibrium

(** Solve best-response thresholds and defender win probability given [leak_threshold]. *)
val solve_with_leak : ?leak_threshold:float -> unit -> leakage_solution

(** Simulate a single symmetric match with threshold [t]; returns 1.0 if player 1 wins, 0.0 else. *)
val simulate_symmetric_match : Random.State.t -> float -> float

(** Simulate a single match where player 1 uses [defender_t] and player 2
    observes whether player 1's first throw < [leak_d] and plays best response. *)
val simulate_leaked_match :
  Random.State.t -> defender_t:float -> leak_d:float -> float
