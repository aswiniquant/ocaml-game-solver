(** Deterministic seeded Monte Carlo rollout verifier for stochastic games. *)

type summary = {
  trials : int;
  mean : float;
  std_dev : float;
  std_error : float;
  ci95_low : float;
  ci95_high : float;
}

(** Run [trials] independent rollouts starting from [initial_state] using a
    deterministic PRNG [seed] and a single-episode simulator [step_episode]. *)
val estimate :
  seed:int ->
  trials:int ->
  initial_state:'state ->
  step_episode:(Random.State.t -> 'state -> float) ->
  summary
