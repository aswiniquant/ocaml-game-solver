open Core

type symmetric_equilibrium = {
  threshold : float;
  exact_win_prob : float;
  quadrature_win_prob : float;
}

type leakage_solution = {
  leak_threshold : float;
  exploiter_keep_below_d : float;
  exploiter_keep_at_or_above_d : float;
  defender_optimal_threshold : float;
  defender_win_prob : float;
  exact_canonical_win_prob : float;
}

let golden_phi = (sqrt 5.0 -. 1.0) /. 2.0
let canonical_leak_win_prob = (229.0 -. (60.0 *. sqrt 5.0)) /. 192.0

let check01 x =
  if Float.is_nan x || x < 0.0 || x > 1.0 then
    invalid_arg "Robot_javelin: probability/threshold must lie in [0.0, 1.0]"

(* Given an opponent playing reroll threshold t (reroll iff first throw < t),
   the opponent's final distance Z has CDF:
   F_t(z) = z * t + max(0.0, z - t) for z in [0, 1]. *)
let opp_cdf (t : float) (z : float) : float =
  let z_clamped = max 0.0 (min 1.0 z) in
  (z_clamped *. t) +. max 0.0 (z_clamped -. t)

(* Win probability for a player who keeps final throw x against opponent with CDF F. *)
let win_prob_keeping (cdf : float -> float) (x : float) : float = cdf x

(* Win probability for a player who rerolls against opponent with CDF F. *)
let win_prob_rerolling (cdf : float -> float) : float =
  Continuous_game.simpson_integrate ~f:cdf ~a:0.0 ~b:1.0 ~n:2000

let solve_symmetric () : symmetric_equilibrium =
  let f_diff t =
    let cdf = opp_cdf t in
    win_prob_keeping cdf t -. win_prob_rerolling cdf
  in
  let lo = ref 0.0 in
  let hi = ref 1.0 in
  for _ = 1 to 120 do
    let mid = 0.5 *. (!lo +. !hi) in
    if f_diff mid < 0.0 then lo := mid else hi := mid
  done;
  let t_num = 0.5 *. (!lo +. !hi) in
  let cdf_star = opp_cdf golden_phi in
  let keep_win =
    Continuous_game.simpson_integrate ~f:cdf_star ~a:golden_phi ~b:1.0
      ~n:2000
  in
  let reroll_win =
    golden_phi *. win_prob_rerolling cdf_star
  in
  {
    threshold = t_num;
    exact_win_prob = 0.5;
    quadrature_win_prob = keep_win +. reroll_win;
  }

(* Exploiter (Bob) observes binary indicator (defender_first < d) when defender
   uses cutoff t_def.
   - If defender_first < d: defender's final score distribution is U([0, 1])
     (rerolls with prob 1 when d <= t_def; if d > t_def, defender's conditional
     distribution is a mixture of reroll U([0,1]) and kept U([t_def, d])).
   - If defender_first >= d: defender kept a score in [max(d, t_def), 1]. *)
let defender_cdf_given_branch ~(t_def : float) ~(leak_d : float)
    ~(branch_below : bool) (z : float) : float =
  let zc = max 0.0 (min 1.0 z) in
  if branch_below then (
    if leak_d <= 1e-15 then zc
    else if leak_d <= t_def then zc
    else
      (* Defender first throw in [0, leak_d]:
         - in [0, t_def) (mass t_def / leak_d): rerolls -> U([0, 1]), CDF = zc
         - in [t_def, leak_d) (mass (leak_d - t_def)/leak_d): keeps -> U([t_def, leak_d]),
           CDF = clamp((zc - t_def)/(leak_d - t_def), 0, 1) *)
      let w_reroll = t_def /. leak_d in
      let w_keep = 1.0 -. w_reroll in
      let denom = max 1e-15 (leak_d -. t_def) in
      let cdf_kept = max 0.0 (min 1.0 ((zc -. t_def) /. denom)) in
      (w_reroll *. zc) +. (w_keep *. cdf_kept))
  else (
    let low = max leak_d t_def in
    if low >= 1.0 -. 1e-15 then 0.0
    else if zc <= low then 0.0
    else max 0.0 (min 1.0 ((zc -. low) /. (1.0 -. low))))

(* Exploiter chooses keep threshold k in [0, 1] (keeps throw y iff y >= k, else rerolls)
   to minimize defender's win probability against defender's conditional CDF. *)
let exploiter_best_keep ~(t_def : float) ~(leak_d : float)
    ~(branch_below : bool) : float =
  let def_cdf = defender_cdf_given_branch ~t_def ~leak_d ~branch_below in
  let neg_def_win k =
    let p_keep_win =
      Continuous_game.simpson_integrate ~f:def_cdf ~a:k ~b:1.0 ~n:200
    in
    let p_reroll_win = k *. win_prob_rerolling def_cdf in
    -.(p_keep_win +. p_reroll_win)
  in
  let best_k, _ =
    Continuous_game.golden_max ~f:neg_def_win ~lo:0.0 ~hi:1.0 ~tol:1e-7 ~max_iter:50 ()
  in
  best_k

(* Defender's win probability for fixed defender cutoff t_def and leak threshold d,
   assuming exploiter plays optimal response k_below and k_above. *)
let defender_win_given_t ~(t_def : float) ~(leak_d : float) : float =
  let k_below = exploiter_best_keep ~t_def ~leak_d ~branch_below:true in
  let k_above = exploiter_best_keep ~t_def ~leak_d ~branch_below:false in
  let exp_win_against_def_throw ~k def_throw =
    if def_throw < k then
      (* Exploiter rerolls -> U([0, 1]), beats def_throw with prob (1.0 -. def_throw) *)
      1.0 -. def_throw
    else
      (* Exploiter keeps def_throw? No, exploiter draws y ~ U([0,1]); if y >= k
         exploiter keeps y (beats def_throw iff y > def_throw), else rerolls. *)
      let p_reroll_beats = k *. (1.0 -. def_throw) in
      let keep_lo = max k def_throw in
      let p_keep_beats = if keep_lo < 1.0 then 1.0 -. keep_lo else 0.0 in
      p_reroll_beats +. p_keep_beats
  in
  let prob_below = max 0.0 (min 1.0 leak_d) in
  let prob_above = 1.0 -. prob_below in
  let exp_beats_below =
    if prob_below <= 1e-15 then 0.0
    else
      Continuous_game.simpson_integrate
        ~f:(exp_win_against_def_throw ~k:k_below)
        ~a:0.0 ~b:1.0 ~n:400
  in
  let exp_beats_above =
    if prob_above <= 1e-15 then 0.0
    else
      Continuous_game.simpson_integrate
        ~f:(exp_win_against_def_throw ~k:k_above)
        ~a:0.0 ~b:1.0 ~n:400
  in
  let def_win_below = prob_below *. (1.0 -. exp_beats_below) in
  let def_win_above = prob_above *. (1.0 -. exp_beats_above) in
  def_win_below +. def_win_above

let solve_with_leak ?(leak_threshold = golden_phi) () : leakage_solution =
  check01 leak_threshold;
  let best_t, best_win =
    Continuous_game.golden_max
      ~f:(fun t -> defender_win_given_t ~t_def:t ~leak_d:leak_threshold)
      ~lo:0.0 ~hi:1.0 ~tol:1e-7 ~max_iter:50 ()
  in
  let k_below =
    exploiter_best_keep ~t_def:best_t ~leak_d:leak_threshold ~branch_below:true
  in
  let k_above =
    exploiter_best_keep ~t_def:best_t ~leak_d:leak_threshold ~branch_below:false
  in
  {
    leak_threshold;
    exploiter_keep_below_d = k_below;
    exploiter_keep_at_or_above_d = k_above;
    defender_optimal_threshold = best_t;
    defender_win_prob = best_win;
    exact_canonical_win_prob = canonical_leak_win_prob;
  }

let draw_final_throw (rng : Random.State.t) ~(reroll_below : float) : float =
  let x1 = Random.State.float rng 1.0 in
  if x1 < reroll_below then Random.State.float rng 1.0 else x1

let simulate_symmetric_match (rng : Random.State.t) (t : float) : float =
  check01 t;
  let f1 = draw_final_throw rng ~reroll_below:t in
  let f2 = draw_final_throw rng ~reroll_below:t in
  if f1 > f2 then 1.0 else 0.0

let simulate_leaked_with_cutoffs (rng : Random.State.t)
    ~(defender_t : float) ~(leak_d : float) ~(k_below : float)
    ~(k_above : float) : float =
  let x1 = Random.State.float rng 1.0 in
  let f1 =
    if x1 < defender_t then Random.State.float rng 1.0 else x1
  in
  let k2 = if x1 < leak_d then k_below else k_above in
  let f2 = draw_final_throw rng ~reroll_below:k2 in
  if f1 > f2 then 1.0 else 0.0

let simulate_leaked_match (rng : Random.State.t) ~(defender_t : float)
    ~(leak_d : float) : float =
  check01 defender_t;
  check01 leak_d;
  let sol = solve_with_leak ~leak_threshold:leak_d () in
  simulate_leaked_with_cutoffs rng ~defender_t ~leak_d
    ~k_below:sol.exploiter_keep_below_d
    ~k_above:sol.exploiter_keep_at_or_above_d
