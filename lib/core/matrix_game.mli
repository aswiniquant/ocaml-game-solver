(** Two-player zero-sum matrix game utilities, with exact 2x2 saddle solver. *)

type mixed_strategy = {
  probs : float array; (** Non-negative weights summing to 1.0 *)
}

type saddle_solution = {
  value : float;
  row_strategy : mixed_strategy; (** Maximizer strategy *)
  col_strategy : mixed_strategy; (** Minimizer strategy *)
  max_exploitability : float;    (** Numerical residual check *)
}

(** Solve a 2x2 zero-sum game where rows maximize and columns minimize:
    payoff.(i).(j) is the payoff for row action i and col action j. *)
val solve_2x2 : float array array -> saddle_solution

(** Expected payoff x^T M y for row strategy x and col strategy y. *)
val expected_payoff : float array array -> mixed_strategy -> mixed_strategy -> float
