# Mathematical Foundations — `ocaml-game-solver`

---

## 1. `Robot_baseball` — Zero-Sum Stochastic Game on a Ball–Strike DAG


### 1.1 State Space & Transition Structure
In a plate-appearance model parameterized by home-run probability $p \in [0, 1]$:
- Each non-terminal state is a pair $(b, s)$ representing **balls** $b \in \{0, 1, 2, 3\}$ and **strikes** $s \in \{0, 1, 2\}$, starting at $(0, 0)$.
- Terminal boundaries for expected runs:
  - Reaching $b = 4$ (walk) ends the plate appearance with $V(4, s) = 1$.
  - Reaching $s = 3$ (strikeout) ends the plate appearance with $V(b, 3) = 0$.
  - Hitting a home run ends the plate appearance immediately with $4$ runs.
- Every non-terminal step increases $b + s$ or terminates immediately, forming a finite directed acyclic graph (DAG) solvable by exact backward induction.

---

### 1.2 Explicit $2 \times 2$ Payoff Matrix & Strategic Value $V(b, s)$
At state $(b, s)$, **Batter** (maximizer) chooses $\text{Row} \in \{\text{Wait}, \text{Swing}\}$ and **Pitcher** (minimizer) chooses $\text{Col} \in \{\text{Ball}, \text{Strike}\}$:
- $(\text{Wait}, \text{Ball}) \to (b+1, s)$ with continuation value $B = V(b+1, s)$
- $(\text{Wait}, \text{Strike}) \to (b, s+1)$ with continuation value $S = V(b, s+1)$
- $(\text{Swing}, \text{Ball}) \to (b, s+1)$ with continuation value $S = V(b, s+1)$
- $(\text{Swing}, \text{Strike}) \to$ Home Run (payoff $4$) with probability $p$, and $(b, s+1)$ with probability $1 - p$, giving $H = 4p + (1 - p)S$

Writing the stage payoff matrix for expected runs explicitly:
$$M_{\text{runs}}(b, s; p) = \begin{bmatrix} B & S \\ S & H \end{bmatrix}, \qquad H = 4p + (1 - p)S$$

---

### 1.3 Symmetry Lemma & Equilibrium Mixing Probabilities
Notice that $M_{\text{runs}}$ is symmetric with $M_{12} = M_{21} = S$. Whenever $B > S$ and $H > S$ (which holds for $p \in (0, 1)$ since $S < 4 \implies H - S = p(4 - S) > 0$):
- No pure-strategy saddle point exists, so the equilibrium is strictly mixed at every non-terminal state.
- Batter equalizes Pitcher's two pure-column payoffs, and Pitcher equalizes Batter's two pure-row payoffs, yielding the exact same mixing weight for both players:
  $$x_1^*(b, s; p) = y_1^*(b, s; p) = \frac{H - S}{(B - S) + (H - S)}$$
- Substituting $(x_1^*, y_1^*)$ into $x^{*\top} M_{\text{runs}} y^*$ gives the equilibrium value:
  $$V(b, s; p) = \frac{BH - S^2}{(B - S) + (H - S)} = S + \frac{(B - S)(H - S)}{(B - S) + (H - S)}$$

---

### 1.4 Induced Full-Count Reach Probability $Q(b, s; p)$ and $q(p)$
Crucially, the players optimize expected runs $V(b, s; p)$—which fixes the equilibrium strategies $(x_1^*, y_1^*)$ at each state—and we then evaluate the induced probability $Q(b, s; p)$ of reaching the full count $(3, 2)$ under those equilibrium strategies:
- Boundary conditions:
  - $Q(3, 2; p) = 1$
  - $Q(4, s; p) = 0$ (walk ends at-bat before $(3, 2)$)
  - $Q(b, 3; p) = 0$ (strikeout ends at-bat before $(3, 2)$)
- Transition recurrence for $(b, s) \neq (3, 2)$ under equilibrium $(x_1^*, y_1^*)$:
  $$Q(b, s; p) = x_1^* y_1^* \, Q(b+1, s; p) + \Bigl(1 - x_1^* y_1^* - (1 - x_1^*)(1 - y_1^*)p\Bigr) Q(b, s+1; p)$$
  (A home run on $(\text{Swing}, \text{Strike})$ occurs with probability $(1 - x_1^*)(1 - y_1^*)p$ and terminates the at-bat immediately without reaching $(3, 2)$.)
- The puzzle objective is $q(p) = Q(0, 0; p)$, evaluated across $p \in [0, 1]$ to find its maximizing $p^*$ and value $q(p^*)$.

---

### 1.5 Closed-Form Boundary Sanity Check at $(3, 2)$
At state $(b, s) = (3, 2)$, the immediate children are $(4, 2)$ (walk $\implies B = V(4, 2) = 1$) and $(3, 3)$ (strikeout $\implies S = V(3, 3) = 0$). Thus:
$$H = 4p + (1 - p)(0) = 4p$$
$$x_1^*(3, 2; p) = y_1^*(3, 2; p) = \frac{4p - 0}{(1 - 0) + (4p - 0)} = \frac{4p}{1 + 4p}$$
$$V(3, 2; p) = \frac{1 \cdot (4p) - 0^2}{1 + 4p} = \frac{4p}{1 + 4p}$$

---
---

## 2. `Robot_javelin` — Continuous Threshold Equilibrium & Information Leakage

### 2.1 Symmetric Threshold Game on $[0, 1]$
Two players each draw a first throw $X_i \sim \operatorname{Uniform}([0, 1])$ and choose whether to keep $X_i$ or reroll $Y_i \sim \operatorname{Uniform}([0, 1])$ (which must be kept), with the higher final distance winning.
- Under reroll cutoff $t \in [0, 1]$ (reroll iff throw $< t$), an opponent's final distance $Z$ has CDF:
  $$F_t(z) = z \cdot t + \max(0, z - t), \qquad z \in [0, 1]$$
- At the indifference threshold $x = t$, keeping wins with probability $F_t(t) = t^2$, while rerolling wins with probability $\int_0^1 F_t(y)\,dy = t^2 - t + \frac{1}{2}$.
- Setting $t^2 = t^2 - t + \frac{1}{2}$ yields the unique symmetric Nash cutoff:
  $$t^* = \frac{\sqrt{5} - 1}{2} \approx 0.6180339887$$
  with symmetric win probability $\frac{1}{2}$.

---  

### 2.2 Exact Binary Leakage Equations & Counter-Strategy
Suppose Spears (Defender) uses reroll threshold $t_{\text{def}} \in [0, 1]$ on first throw $X_{\text{def}} \sim \operatorname{Uniform}([0, 1])$, and Java-lin (Exploiter) observes the 1-bit indicator $S = \mathbb{I}(X_{\text{def}} < d)$ for fixed leakage threshold $d = \phi = \frac{\sqrt{5} - 1}{2}$:

- **Case $S = 1$ ($X_{\text{def}} < d$):**
  - If $t_{\text{def}} \le d$, Spears rerolls $Y_{\text{def}} \sim \operatorname{Uniform}([0, 1])$ with probability $t_{\text{def}}/d$ and keeps $X_{\text{def}} \in [t_{\text{def}}, d)$ with probability $1 - t_{\text{def}}/d$.
  - If $t_{\text{def}} > d$, Spears always rerolls ($Y_{\text{def}} \sim \operatorname{Uniform}([0, 1])$).
  - Exploiter chooses keep threshold $k_1$ (rerolling iff throw $< k_1$) by equating the keep win probability $F_{\text{def}\mid S=1}(k_1)$ to the reroll win probability $\int_0^1 F_{\text{def}\mid S=1}(y)\,dy$.

- **Case $S = 0$ ($X_{\text{def}} \ge d$):**
  - If $t_{\text{def}} \le d$, Spears keeps $X_{\text{def}} \sim \operatorname{Uniform}([d, 1])$, so Exploiter's optimal keep cutoff is $k_0 = \frac{1 + d^2}{2}$.
  - If $t_{\text{def}} > d$, Spears rerolls for $X_{\text{def}} \in [d, t_{\text{def}})$ and keeps for $X_{\text{def}} \in [t_{\text{def}}, 1]$, with Exploiter choosing $k_0$ to minimize Spears's conditional win probability.

- **Information Monotonicity & Closed-Form Reference:**
  - Leaking 1 bit of signal cannot help the defender relative to the symmetric equilibrium payoff $\frac{1}{2}$, so $V_{\text{def}}(t_{\text{def}}^*, d) < \frac{1}{2}$ for non-trivial leakage $d \in (0, 1)$.
  - Depending on signal convention (threshold indicator $\mathbb{I}(X_{\text{def}} < d)$ vs. reroll indicator), the optimal thresholds and defender win probability admit closed-form algebraic roots (such as $t_{\text{def}}^* = \frac{5 - \sqrt{5}}{4} \approx 0.6909830056$ and $\frac{229 - 60\sqrt{5}}{192} \approx 0.4939370904$ under the canonical leakage benchmark), which our numerical quadrature and golden-section solver verify.

---
---

## 3. Robot_swimming_trials

With $3N - 1$ opponents choosing uniformly among $N$ races, the DP recurrence
$$P(R, m, n) = \frac{m}{m+n} P(R-1, m, n) + \frac{n}{m+n} P(R-1, m+1, n-1)$$
gives the probability that all races receive at least one bid.

* **Base cases:** $P(R, m, 0) = 1$ for all $R \ge 0$ (all $N$ races already have at least one opponent), and $P(0, m, n) = 0$ for $n > 0$ (no opponents remain while $n$ races are still uncovered).
* **Equilibrium threshold:** A single robot can claim an uncovered race with probability $1 - P(3N-1, 0, N)$, which at $N = 8$ ($3N - 1 = 23$ opponents) gives $1 - P(23, 0, 8) \approx 0.334578 > \frac{1}{3}$, breaking the single-race all-in strategy as a symmetric Nash equilibrium.
* **Inclusion–exclusion cross-check:** An independent analytical identity for OCaml test verification is
  $$P_{\text{uncovered}}(N) = 1 - P(3N-1, 0, N) = \sum_{k=1}^{N} (-1)^{k-1} \binom{N}{k} \left(1 - \frac{k}{N}\right)^{3N-1}.$$

---
---

## 4. Hooks_11

An $n \times n$ grid decomposes into $n$ nested L-shaped hooks indexed by arm length $k \in \{1, \dots, n\}$, where hook $k$ has cardinality $2k - 1$ and the telescoping sum satisfies
$$\sum_{k=1}^{n} (2k - 1) = n^2.$$
For general $n$, the $n$ hooks partition all $n^2$ cells into odd cardinalities $1, 3, 5, \dots, 2n - 1$; note that *Hooks 11* refers to the 11th puzzle in the Jane Street *Hooks* series and uses a $9 \times 9$ grid, while our solver and invariants parameterize cleanly over any $n \times n$ grid.

---

### Constraint Families
1. **Hook cardinality & entry assignment:** Each hook $k$ of size $2k - 1$ admits a specified multiset/value assignment consistent with its arm geometry and hook-level rules.
2. **Row and column uniqueness / line rules:** Assigned values within every row and column respect uniqueness and any row/column sum or count constraints.
3. **Adjacency & local interaction constraints:** Neighboring cells (orthogonally or diagonally, as governed by the puzzle rules) satisfy non-conflict and ordering conditions.
4. **Global & boundary invariants:** Total placed counts, row/column/hook capacities, and boundary conditions remain consistent across the full $n \times n$ board.

---

### Search & Pruning Invariants (`lib/core/search.ml` + `lib/puzzles/hooks_11.ml`)
* **Capacity & bound pruning:** A partial assignment is pruned immediately if any row, column, or hook cannot reach its required count/sum with remaining open slots, or already exceeds an upper bound.
* **Forward checking / domain consistency:** Placing a value narrows valid domains in affected rows, columns, and adjacent cells; if any remaining required item has zero valid placements, backtrack immediately.
* **Deterministic variable ordering & invariant preservation:** Branching selects the most-constrained hook or cell first while preserving partition disjointness, grid bounds, and deterministic traversal across runs.

---

