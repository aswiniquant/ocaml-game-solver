(lang dune 3.16)
(name ocaml_game_solver)
(generate_opam_files true)

(package
 (name ocaml_game_solver)
 (synopsis "Exact game-theoretic, stochastic DP, and combinatorial puzzle solver in OCaml")
 (depends
  (ocaml (>= 5.1))
  (dune (>= 3.16))))
