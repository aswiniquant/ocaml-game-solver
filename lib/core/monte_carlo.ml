type summary = {
  trials : int;
  mean : float;
  std_dev : float;
  std_error : float;
  ci95_low : float;
  ci95_high : float;
}

let estimate ~seed ~trials ~initial_state ~step_episode =
  if trials <= 0 then
    invalid_arg "Monte_carlo.estimate: trials must be positive";
  let rng = Random.State.make [| seed |] in
  let n = ref 0 in
  let mean = ref 0.0 in
  let m2 = ref 0.0 in
  for _ = 1 to trials do
    let x = step_episode rng initial_state in
    incr n;
    let nf = float_of_int !n in
    let delta = x -. !mean in
    mean := !mean +. (delta /. nf);
    let delta2 = x -. !mean in
    m2 := !m2 +. (delta *. delta2)
  done;
  let variance =
    if !n > 1 then !m2 /. float_of_int (!n - 1) else 0.0
  in
  let std_dev = sqrt (max 0.0 variance) in
  let std_error = std_dev /. sqrt (float_of_int !n) in
  let margin = 1.959963984540054 *. std_error in
  {
    trials = !n;
    mean = !mean;
    std_dev;
    std_error;
    ci95_low = !mean -. margin;
    ci95_high = !mean +. margin;
  }
