(** Numerical integration and 1D optimization helpers over [a, b]. *)

(** Composite Simpson's rule over [n] subintervals (automatically made even). *)
val simpson_integrate : f:(float -> float) -> a:float -> b:float -> n:int -> float

(** Golden-section search maximizing [f] on [lo, hi] to tolerance [tol].
    Returns (arg_max, max_val). *)
val golden_max :
  f:(float -> float) -> lo:float -> hi:float -> ?tol:float -> ?max_iter:int ->
  unit -> float * float
