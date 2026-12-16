module type STATE = sig
  type t
  val compare : t -> t -> int
  val hash : t -> int
end

module Make (S : STATE) = struct
  type 'policy transition_result = {
    value : float;
    policy : 'policy;
  }

  let solve_dag ~ordered_states ~eval_state =
    let n = max 16 (List.length ordered_states * 2) in
    let values = Hashtbl.create n in
    let policies = Hashtbl.create n in
    List.iter
      (fun state ->
        let res = eval_state state values in
        Hashtbl.replace values state res.value;
        Hashtbl.replace policies state res.policy)
      ordered_states;
    (values, policies)
end
