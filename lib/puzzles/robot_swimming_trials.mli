type trial_summary = {
  n_races : int;
  total_robots : int;
  uncovered_win_prob : float;
  exceeds_one_third : bool;
}

val dp_all_covered : r_opponents:int -> m_covered:int -> n_uncovered:int -> float
val solve_for_n : int -> trial_summary
val find_smallest_n_above : float -> int * trial_summary
val simulate_trial : Random.State.t -> n_races:int -> float
val inclusion_exclusion_uncovered_prob : int -> float
