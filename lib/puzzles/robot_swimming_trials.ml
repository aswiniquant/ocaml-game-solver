type trial_summary = {
  n_races : int;
  total_robots : int;
  uncovered_win_prob : float;
  exceeds_one_third : bool;
}

let dp_all_covered ~(r_opponents : int) ~(m_covered : int)
    ~(n_uncovered : int) : float =
  if r_opponents < 0 || m_covered < 0 || n_uncovered < 0 then
    invalid_arg "Robot_swimming_trials.dp_all_covered: negative count";
  let r_max = r_opponents in
  let m_max = m_covered + n_uncovered in
  let n_max = n_uncovered in
  (* memo.(r).(m).(n) stores P(R=r, covered=m, uncovered=n) *)
  let memo =
    Array.init (r_max + 1) (fun _ ->
        Array.init (m_max + 1) (fun _ -> Array.make (n_max + 1) (-1.0)))
  in
  let rec go r m n =
    if n = 0 then 1.0
    else if r = 0 then 0.0
    else
      let cached = memo.(r).(m).(n) in
      if cached >= 0.0 then cached
      else
        let denom = float_of_int (m + n) in
        let p_stay_covered =
          if m = 0 then 0.0
          else float_of_int m /. denom *. go (r - 1) m n
        in
        let p_cover_new =
          float_of_int n /. denom *. go (r - 1) (m + 1) (n - 1)
        in
        let ans = p_stay_covered +. p_cover_new in
        memo.(r).(m).(n) <- ans;
        ans
  in
  go r_opponents m_covered n_uncovered

let solve_for_n (n_races : int) : trial_summary =
  if n_races <= 0 then
    invalid_arg "Robot_swimming_trials.solve_for_n: n_races must be positive";
  let opp_count = (3 * n_races) - 1 in
  let p_all_covered =
    dp_all_covered ~r_opponents:opp_count ~m_covered:0 ~n_uncovered:n_races
  in
  let p_win = 1.0 -. p_all_covered in
  {
    n_races;
    total_robots = 3 * n_races;
    uncovered_win_prob = p_win;
    exceeds_one_third = p_win > (1.0 /. 3.0);
  }

let find_smallest_n_above (target : float) : int * trial_summary =
  let rec search n =
    let summary = solve_for_n n in
    if summary.uncovered_win_prob > target then (n, summary)
    else search (n + 1)
  in
  search 1

let simulate_trial (rng : Random.State.t) ~(n_races : int) : float =
  if n_races <= 0 then
    invalid_arg "Robot_swimming_trials.simulate_trial: n_races must be positive";
  let opp_count = (3 * n_races) - 1 in
  let covered = Array.make n_races false in
  for _ = 1 to opp_count do
    let race_idx = Random.State.int rng n_races in
    covered.(race_idx) <- true
  done;
  let has_uncovered = ref false in
  for i = 0 to n_races - 1 do
    if not covered.(i) then has_uncovered := true
  done;
  if !has_uncovered then 1.0 else 0.0

let binom_float (n : int) (k : int) : float =
  if k < 0 || k > n then 0.0
  else
    let k_eff = min k (n - k) in
    let acc = ref 1.0 in
    for i = 1 to k_eff do
      acc := !acc *. float_of_int (n - k_eff + i) /. float_of_int i
    done;
    !acc

let inclusion_exclusion_uncovered_prob (n_races : int) : float =
  if n_races <= 0 then
    invalid_arg
      "Robot_swimming_trials.inclusion_exclusion_uncovered_prob: n_races must be positive";
  let opp_count = float_of_int ((3 * n_races) - 1) in
  let n_f = float_of_int n_races in
  let sum = ref 0.0 in
  for k = 1 to n_races do
    let sign = if k mod 2 = 1 then 1.0 else -1.0 in
    let c = binom_float n_races k in
    let base = 1.0 -. (float_of_int k /. n_f) in
    let term = sign *. c *. (base ** opp_count) in
    sum := !sum +. term
  done;
  !sum
