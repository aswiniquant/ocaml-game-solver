# Mathematical Foundations — `ocaml-game-solver`

## 1. `Robot_baseball` — Zero-Sum Stochastic Game on a Ball–Strike DAG

### 1.1 State Space & Transition Structure
In a plate-appearance model parameterized by home-run probability $p \in [0, 1]$:
- Each non-terminal state is a pair $(b, s)$ representing **balls** $b \in \{0, 1, 2, 3\}$ and **strikes** $s \in \{0, 1, 2\}$, starting at $(0, 0)$.
- Terminal boundaries for expected runs:
  - Reaching $b = 4$ (walk) ends the plate appearance with $V(4, s) = 1$.
  - Reaching $s = 3$ (strikeout) ends the plate appearance with $V(b, 3) = 0$.
  - Hitting a home run ends the plate appearance immediately with $4$ runs.
- Every non-terminal step increases $b + s$ or terminates immediately, forming a finite directed acyclic graph (DAG) solvable by exact backward induction.

### 1.2 Explicit $2 \times 2$ Payoff Matrix & Strategic Value $V(b, s)$
At state $(b, s)$, **Batter** (maximizer) chooses $\text{Row} \in \{\text{Wait}, \text{Swing}\}$ and **Pitcher** (minimizer) chooses $\text{Col} \in \{\text{Ball}, \text{Strike}\}$:
- $(\text{Wait}, \text{Ball}) \to (b+1, s)$ with continuation value $B = V(b+1, s)$
- $(\text{Wait}, \text{Strike}) \to (b, s+1)$ with continuation value $S = V(b, s+1)$
- $(\text{Swing}, \text{Ball}) \to (b, s+1)$ with continuation value $S = V(b, s+1)$
- $(\text{Swing}, \text{Strike}) \to$ Home Run (payoff $4$) with probability $p$, and $(b, s+1)$ with probability $1 - p$, giving $H = 4p + (1 - p)S$

Writing the stage payoff matrix for expected runs explicitly:
$$M_{\text{runs}}(b, s; p) = \begin{bmatrix} B & S \\ S & H \end{bmatrix}, \qquad H = 4p + (1 - p)S$$

### 1.3 Symmetry Lemma & Equilibrium Mixing Probabilities
Notice that $M_{\text{runs}}$ is symmetric with $M_{12} = M_{21} = S$. Whenever $B > S$ and $H > S$ (which holds for $p \in (0, 1)$ since $S < 4 \implies H - S = p(4 - S) > 0$):
- No pure-strategy saddle point exists, so the equilibrium is strictly mixed at every non-terminal state.
- Batter equalizes Pitcher's two pure-column payoffs, and Pitcher equalizes Batter's two pure-row payoffs, yielding the exact same mixing weight for both players:
  $$x_1^*(b, s; p) = y_1^*(b, s; p) = \frac{H - S}{(B - S) + (H - S)}$$
- Substituting $(x_1^*, y_1^*)$ into $x^{*\top} M_{\text{runs}} y^*$ gives the equilibrium value:
  $$V(b, s; p) = \frac{BH - S^2}{(B - S) + (H - S)} = S + \frac{(B - S)(H - S)}{(B - S) + (H - S)}$$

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

### 1.5 Closed-Form Boundary Sanity Check at $(3, 2)$
At state $(b, s) = (3, 2)$, the immediate children are $(4, 2)$ (walk $\implies B = V(4, 2) = 1$) and $(3, 3)$ (strikeout $\implies S = V(3, 3) = 0$). Thus:
$$H = 4p + (1 - p)(0) = 4p$$
$$x_1^*(3, 2; p) = y_1^*(3, 2; p) = \frac{4p - 0}{(1 - 0) + (4p - 0)} = \frac{4p}{1 + 4p}$$
$$V(3, 2; p) = \frac{1 \cdot (4p) - 0^2}{1 + 4p} = \frac{4p}{1 + 4p}$$
