(** Exact backward-induction solver over finite directed acyclic state graphs. *)

module type STATE = sig
  type t
  val compare : t -> t -> int
  val hash : t -> int
end

module Make (S : STATE) : sig
  type 'policy transition_result = {
    value : float;
    policy : 'policy;
  }

  (** Given an ordered list of states from terminal/downstream states back to
      root states, and a state evaluator that reads already-solved child values
      from the memo table, compute exact values for all reachable states. *)
  val solve_dag :
    ordered_states:S.t list ->
    eval_state:(S.t -> (S.t, float) Hashtbl.t -> 'policy transition_result) ->
    (S.t, float) Hashtbl.t * (S.t, 'policy) Hashtbl.t
end
