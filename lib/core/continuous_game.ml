let simpson_integrate ~(f : float -> float) ~(a : float) ~(b : float)
    ~(n : int) : float =
  if n <= 0 then invalid_arg "Continuous_game.simpson_integrate: n must be > 0";
  let steps = if n mod 2 = 0 then n else n + 1 in
  let h = (b -. a) /. float_of_int steps in
  let sum_odd = ref 0.0 in
  let sum_even = ref 0.0 in
  for i = 1 to steps - 1 do
    let x = a +. (float_of_int i *. h) in
    let y = f x in
    if i mod 2 = 1 then sum_odd := !sum_odd +. y else sum_even := !sum_even +. y
  done;
  (h /. 3.0) *. (f a +. f b +. (4.0 *. !sum_odd) +. (2.0 *. !sum_even))

let golden_max ~(f : float -> float) ~(lo : float) ~(hi : float)
    ?(tol = 1e-12) ?(max_iter = 120) () : float * float =
  if hi < lo then invalid_arg "Continuous_game.golden_max: hi must be >= lo";
  let inv_phi = (sqrt 5.0 -. 1.0) /. 2.0 in
  let a = ref lo in
  let b = ref hi in
  let c = ref (!b -. (inv_phi *. (!b -. !a))) in
  let d = ref (!a +. (inv_phi *. (!b -. !a))) in
  let fc = ref (f !c) in
  let fd = ref (f !d) in
  let iter = ref 0 in
  while !iter < max_iter && (!b -. !a) > tol do
    incr iter;
    if !fc > !fd then (
      b := !d;
      d := !c;
      fd := !fc;
      c := !b -. (inv_phi *. (!b -. !a));
      fc := f !c)
    else (
      a := !c;
      c := !d;
      fc := !fd;
      d := !a +. (inv_phi *. (!b -. !a));
      fd := f !d)
  done;
  let x_best = 0.5 *. (!a +. !b) in
  (x_best, f x_best)
