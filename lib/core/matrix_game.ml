type mixed_strategy = {
  probs : float array;
}

type saddle_solution = {
  value : float;
  row_strategy : mixed_strategy;
  col_strategy : mixed_strategy;
  max_exploitability : float;
}

let expected_payoff (m : float array array) (row_s : mixed_strategy)
    (col_s : mixed_strategy) : float =
  let acc = ref 0.0 in
  for i = 0 to Array.length m - 1 do
    for j = 0 to Array.length m.(i) - 1 do
      acc := !acc +. (row_s.probs.(i) *. m.(i).(j) *. col_s.probs.(j))
    done
  done;
  !acc

let compute_exploitability (m : float array array) (row_s : mixed_strategy)
    (col_s : mixed_strategy) (val_est : float) : float =
  let max_row_dev =
    let best = ref neg_infinity in
    for i = 0 to Array.length m - 1 do
      let v = ref 0.0 in
      for j = 0 to Array.length m.(i) - 1 do
        v := !v +. (m.(i).(j) *. col_s.probs.(j))
      done;
      if !v > !best then best := !v
    done;
    max 0.0 (!best -. val_est)
  in
  let max_col_dev =
    let worst = ref infinity in
    for j = 0 to Array.length m.(0) - 1 do
      let v = ref 0.0 in
      for i = 0 to Array.length m - 1 do
        v := !v +. (row_s.probs.(i) *. m.(i).(j))
      done;
      if !v < !worst then worst := !v
    done;
    max 0.0 (val_est -. !worst)
  in
  max max_row_dev max_col_dev

let solve_2x2 (m : float array array) : saddle_solution =
  if Array.length m <> 2 || Array.length m.(0) <> 2 || Array.length m.(1) <> 2
  then invalid_arg "Matrix_game.solve_2x2: expected 2x2 payoff matrix";
  let a = m.(0).(0) in
  let b = m.(0).(1) in
  let c = m.(1).(0) in
  let d = m.(1).(1) in
  let row0_min = min a b in
  let row1_min = min c d in
  let maximin = max row0_min row1_min in
  let col0_max = max a c in
  let col1_max = max b d in
  let minimax = min col0_max col1_max in
  if Float.abs (maximin -. minimax) <= 1e-13 then (
    let row_probs =
      if row0_min >= row1_min then [| 1.0; 0.0 |] else [| 0.0; 1.0 |]
    in
    let col_probs =
      if col0_max <= col1_max then [| 1.0; 0.0 |] else [| 0.0; 1.0 |]
    in
    let row_s = { probs = row_probs } in
    let col_s = { probs = col_probs } in
    let value = expected_payoff m row_s col_s in
    let max_exploitability = compute_exploitability m row_s col_s value in
    { value; row_strategy = row_s; col_strategy = col_s; max_exploitability })
  else
    let denom = (a -. b) -. (c -. d) in
    if Float.abs denom <= 1e-15 then
      invalid_arg "Matrix_game.solve_2x2: degenerate non-saddle matrix";
    let p_raw = (d -. b) /. denom in
    let q_raw = (d -. c) /. denom in
    let clamp01 x = max 0.0 (min 1.0 x) in
    let p = clamp01 p_raw in
    let q = clamp01 q_raw in
    let row_s = { probs = [| p; 1.0 -. p |] } in
    let col_s = { probs = [| q; 1.0 -. q |] } in
    let value = expected_payoff m row_s col_s in
    let max_exploitability = compute_exploitability m row_s col_s value in
    { value; row_strategy = row_s; col_strategy = col_s; max_exploitability }
