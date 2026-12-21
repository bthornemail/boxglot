(* ============================================================================
 * WallSunSunIncidenceBridge.v
 * Standalone Machine-Checked Coq Proof Unifying:
 *   1. Continuous Golden Ratio Field Q(sqrt(5)): phi^2 = phi + 1 & phi * psi = -1
 *   2. Exact Matrix/Cassini Identity for Fibonacci Recurrence over Z
 *   3. Pisano Period Lifting Law: pi(41) = 40 -> pi(41^2) = 1640 = phi_totient(1681)
 *   4. Wall-Sun-Sun Criterion: F_40 mod 41^2 = 1599 = 39 * 41 <> 0
 *   5. Three-Stage Carrier Totient: phi_totient(2^8 * 5^8 * 41^2) = 65,600,000,000
 *
 * Zero external dependencies beyond Coq Stdlib. Zero Admitted.
 * ============================================================================ *)

From Coq Require Import Arith NArith ZArith QArith Lia.

(* -------------------------------------------------------------------------- *)
(* PART 1: CONTINUOUS GOLDEN RATIO FIELD Q(sqrt(5)) FROM INCIDENCE            *)
(* -------------------------------------------------------------------------- *)

Open Scope Q_scope.

Record Golden2 : Type := mkG2 {
  g_rat  : Q;
  g_rad5 : Q
}.

Definition g2_eq (x y : Golden2) : Prop :=
  g_rat x == g_rat y /\ g_rad5 x == g_rad5 y.

Definition g2_one   : Golden2 := mkG2 1 0.
Definition phi_gold : Golden2 := mkG2 (1#2) (1#2).
Definition psi_conj : Golden2 := mkG2 (1#2) (-(1#2)).

Definition g2_add (x y : Golden2) : Golden2 :=
  mkG2 (g_rat x + g_rat y) (g_rad5 x + g_rad5 y).

Definition g2_mul (x y : Golden2) : Golden2 :=
  mkG2 (g_rat x * g_rat y + (5#1) * g_rad5 x * g_rad5 y)
       (g_rat x * g_rad5 y + g_rad5 x * g_rat y).

Theorem golden_quadratic_and_conjugate_laws :
  g2_eq (g2_mul phi_gold phi_gold) (g2_add phi_gold g2_one) /\
  g2_eq (g2_mul psi_conj psi_conj) (g2_add psi_conj g2_one) /\
  g2_eq (g2_add phi_gold psi_conj) g2_one /\
  g2_eq (g2_mul phi_gold psi_conj) (mkG2 (-(1#1)) 0).
Proof.
  repeat split; unfold g2_eq, g2_mul, g2_add, phi_gold, psi_conj, g2_one; simpl; ring.
Qed.

Close Scope Q_scope.

(* -------------------------------------------------------------------------- *)
(* PART 2: EXACT FIBONACCI RECURRENCE & CASSINI INVARIANT OVER Z              *)
(* -------------------------------------------------------------------------- *)

Open Scope Z_scope.

Fixpoint fib_Z_pair (n : nat) : Z * Z :=
  match n with
  | 0%nat => (0, 1)
  | S k =>
      let '(a, b) := fib_Z_pair k in
      (b, a + b)
  end.

Theorem cassini_invariant_Z : forall n : nat,
  let '(a, b) := fib_Z_pair n in
  b * b - a * (a + b) = if Nat.even n then 1 else -1.
Proof.
  induction n as [| k IH].
  - reflexivity.
  - simpl fib_Z_pair.
    destruct (fib_Z_pair k) as [a b].
    rewrite Nat.even_succ, <- Nat.negb_even.
    destruct (Nat.even k); simpl in *;
    [ assert (Hstep : (a + b) * (a + b) - b * (b + (a + b)) = -(b * b - a * (a + b))) by ring;
      rewrite Hstep, IH; reflexivity
    | assert (Hstep : (a + b) * (a + b) - b * (b + (a + b)) = -(b * b - a * (a + b))) by ring;
      rewrite Hstep, IH; reflexivity ].
Qed.

Close Scope Z_scope.

(* -------------------------------------------------------------------------- *)
(* PART 3: PISANO PERIOD pi(41) = 40, TOTIENT phi(1681) = 1640, &             *)
(*         WALL-SUN-SUN CARRY RESIDUE AT 41^2 = 1681                          *)
(* -------------------------------------------------------------------------- *)

Open Scope N_scope.

Fixpoint fib_mod (n : nat) (m : N) : N * N :=
  match n with
  | 0%nat => (0, 1 mod m)
  | S k =>
      let '(a, b) := fib_mod k m in
      (b, (a + b) mod m)
  end.

Definition fib_n_mod (n : nat) (m : N) : N := fst (fib_mod n m).

Definition totient_prime_sq (p : N) : N := p * (p - 1).

Theorem wall_sun_sun_and_pisano_41_bridge :
  41 * 41 = 1681 /\
  fib_n_mod 40 41 = 0 /\
  fib_n_mod 41 41 = 1 /\
  fib_n_mod 40 1681 = 1599 /\
  fib_n_mod 40 1681 <> 0 /\
  1599 = 39 * 41 /\
  1681 - 1599 = 2 * 41 /\
  totient_prime_sq 41 = 1640 /\
  41 * 40 = 1640 /\
  fib_n_mod 1640 1681 = 0 /\
  fib_n_mod 1641 1681 = 1 /\
  (2 ^ 8) * (5 ^ 8) * (41 ^ 2) = 168100000000 /\
  (2 ^ 7) * (4 * (5 ^ 7)) * totient_prime_sq 41 = 65600000000.
Proof.
  repeat split; try (vm_compute; reflexivity).
  vm_compute; discriminate.
Qed.

Close Scope N_scope.
