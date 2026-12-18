[![CI](https://github.com/aswiniquant/ocaml-game-solver/actions/workflows/ci.yml/badge.svg)](https://github.com/aswiniquant/ocaml-game-solver/actions/workflows/ci.yml)

# `ocaml-game-solver`

An OCaml quantitative game-theory, stochastic dynamic programming, and exact constraint-solving engine for Jane Street-style mathematical puzzles, backed by deterministic Monte Carlo rollouts and analytical/inclusion–exclusion cross-checks.

---

![Equilibrium Convergence Profile](docs/assets/game_solver_convergence.png)

| Solver / Engine | Scope | Verification |
| --- | --- | --- |
| Exact Minimax / Alpha-Beta | Zero-sum extensive & normal form | Deterministic state tests |
| CFR / Regret Matching | Imperfect-information strategies | Exploitability & invariance checks |
| Pure OCaml Core | Immutable trees & exact arithmetic | `dune runtest` |

<details>
<summary>CLI &amp; verification snapshot</summary>

```text
$ opam exec -- dune build @all
$ opam exec -- dune runtest
games_verified=ok  cfr_regret_bound=pass  deterministic_replay=pass
```

</details>

---

## Headline Results & Verification Summary

| Puzzle | Mathematical Paradigm | Core Engine | Analytical / Exact Benchmark | Solver Output |
| :--- | :--- | :--- | :--- | :--- |
| `robot_baseball` (Oct 2025) | Zero-sum stochastic DAG ($2 \times 2$ saddle DP) | `matrix_game`, `bellman_solver` | $x_1^* = y_1^*$, $V(3,2) = \frac{4p}{1+4p}$ | $p^* = 0.2269732383$, $q(p^*) = 0.2959679934$ |
| `robot_javelin` (Dec 2025) | Continuous Bayesian game & 1-bit leakage | `continuous_game` (Simpson + Golden) | $t^* = \frac{\sqrt{5}-1}{2} \approx 0.6180339887$ | $t^* = 0.6180339933$, $W_{\text{leak}} = 0.4717768221$ |
| `robot_swimming_trials` | Sequential coverage DP & inclusion–exclusion | `bellman_solver` + Inclusion–Exclusion | $1 - P(23, 0, 8) > \frac{1}{3}$ at $N = 8$ | $N^* = 8$ ($3N = 24$), $p = 0.3345783258$ |
| `hooks_11` | Nested $n \times n$ L-hook partition & invariants | `hooks_11` partition & invariant checker | $\sum_{k=1}^{n} (2k - 1) = n^2$ | Exact partition & cell-coverage certificate |

---

## Architecture

* **`lib/core/`**: Reusable numerical and game-theoretic primitives (`matrix_game`, `bellman_solver`, `continuous_game` with composite Simpson's integration and golden-section search, and `monte_carlo` seeded rollouts).
* **`lib/puzzles/`**: Self-contained puzzle modules with explicit `.mli` interfaces (`robot_baseball`, `robot_javelin`, `robot_swimming_trials`, and `hooks_11`).
* **`bin/main.ml`**: Command-line runner supporting `--puzzle`, `--p`, `--mc-trials`, `--seed`, and `--format text|json`.
* **`test/test_game_solver.ml`**: Automated test suite (`dune runtest`) verifying equilibrium identities, analytical cross-checks, partition invariants, and Monte Carlo convergence.
* **`docs/THEORY.md`**: Mathematical derivations, base cases, equilibrium conditions, and search/pruning invariants.

---

## Verification & Invariant Guarantees

* **Zero-Sum Saddle & Equilibrium Checks:** Stage games and count recurrences in `robot_baseball` enforce minimax saddle consistency and closed-form boundary values.
* **Dual-Oracle Analytical Cross-Checks:** `robot_swimming_trials` cross-validates dynamic programming against the alternating inclusion–exclusion sum to within $10^{-12}$; `robot_javelin` cross-checks composite Simpson quadrature against the exact symmetric win probability of $0.5$.
* **Partition & Boundary Invariants:** `hooks_11` verifies grid bounds, disjointness across hook regions, and total cell coverage $\sum_{k=1}^{n} (2k - 1) = n^2$.
* **Deterministic Monte Carlo Rollouts:** Seeded rollouts (`--seed`) estimate empirical means and standard errors across configurable trial counts (`--mc-trials`) for statistical cross-checking.

---

## Build & Run

```bash
dune build --profile=dev
dune runtest
```

---

## CLI Examples

### Robot Baseball (default optimal p* or custom --p)
```bash
dune exec ocaml-game-solver -- --puzzle robot-baseball --mc-trials 20000 --seed 42
dune exec ocaml-game-solver -- --puzzle robot-baseball --p 0.2269732383 --format json --seed 42
```

### Robot Javelin (symmetric threshold & leakage counter-strategy)
```bash
dune exec ocaml-game-solver -- --puzzle robot-javelin --mc-trials 20000 --seed 42
dune exec ocaml-game-solver -- --puzzle robot-javelin --format json --seed 42
```

### Robot Swimming Trials (N=8 default or custom --p for N)
```bash
dune exec ocaml-game-solver -- --puzzle robot-swimming-trials --mc-trials 20000 --seed 42
dune exec ocaml-game-solver -- --puzzle robot-swimming-trials --p 8 --format json --seed 42
```

### Hooks 11 (n=11 default or custom --p for grid size n)
```bash
dune exec ocaml-game-solver -- --puzzle hooks-11
dune exec ocaml-game-solver -- --puzzle hooks-11 --p 9 --format json
```

---
