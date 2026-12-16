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

val build_hooks : int -> hook_region list
val verify_partition : grid_size:int -> hook_region list -> bool
val solve_hooks : int -> puzzle_solution
