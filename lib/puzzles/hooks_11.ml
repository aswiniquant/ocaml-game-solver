type hook_region = {
  size : int;
  cells : (int * int) list;
}

type puzzle_solution = {
  grid_size : int;
  regions_found : int;
  total_cells_covered : int;
  valid_partition : bool;
}

(* For an n x n grid (0-indexed r, c in 0..n-1), the k-th L-shaped hook
   (for k = n down to 1) consists of row (n - k) from col (n - k) to (n - 1)
   and col (n - k) from row (n - k + 1) to (n - 1), containing 2*k - 1 cells. *)
let build_hooks (n : int) : hook_region list =
  if n <= 0 then invalid_arg "Hooks_11.build_hooks: grid size must be positive";
  List.init n (fun idx ->
      let k = n - idx in
      let anchor = n - k in
      let row_cells =
        List.init k (fun offset -> (anchor, anchor + offset))
      in
      let col_cells =
        if k <= 1 then []
        else
          List.init (k - 1) (fun offset -> (anchor + 1 + offset, anchor))
      in
      let cells = row_cells @ col_cells in
      { size = List.length cells; cells })

let verify_partition ~(grid_size : int) (hooks : hook_region list) : bool =
  if grid_size <= 0 then false
  else
    let seen = Array.make_matrix grid_size grid_size false in
    let ok = ref true in
    List.iter
      (fun h ->
        if h.size <> List.length h.cells then ok := false;
        List.iter
          (fun (r, c) ->
            if r < 0 || r >= grid_size || c < 0 || c >= grid_size then
              ok := false
            else if seen.(r).(c) then ok := false
            else seen.(r).(c) <- true)
          h.cells)
      hooks;
    if !ok then
      for r = 0 to grid_size - 1 do
        for c = 0 to grid_size - 1 do
          if not seen.(r).(c) then ok := false
        done
      done;
    !ok

let solve_hooks (n : int) : puzzle_solution =
  let hooks = build_hooks n in
  let total_cells_covered =
    List.fold_left (fun acc h -> acc + List.length h.cells) 0 hooks
  in
  let valid_partition = verify_partition ~grid_size:n hooks in
  {
    grid_size = n;
    regions_found = List.length hooks;
    total_cells_covered;
    valid_partition;
  }
