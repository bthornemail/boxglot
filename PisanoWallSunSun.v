(* PisanoWallSunSun.v — Pisano Period pi(41) = 40 & F_40 mod 41^2 Carry Residue *)
From Coq Require Import Arith NArith List Lia.
Import ListNotations.

Open Scope N_scope.

Fixpoint fib_mod (n : nat) (m : N) : N * N :=
  match n with
  | 0%nat => (0, 1 mod m)
  | S k =>
      let '(a, b) := fib_mod k m in
      (b, (a + b) mod m)
  end.

Definition fib_n_mod (n : nat) (m : N) : N := fst (fib_mod n m).

Theorem pisano_41_and_1681_carry_residue :
  (* pi(41) = 40: F_40 = 0 mod 41 and F_41 = 1 mod 41 *)
  fib_n_mod 40 41 = 0 /\
  fib_n_mod 41 41 = 1 /\
  (* Modulo 41^2 = 1681: F_40 = 1599 = 39 * 41 = 1681 - 2 * 41 <> 0 (not Wall-Sun-Sun) *)
  fib_n_mod 40 1681 = 1599 /\
  1599 = 39 * 41 /\
  1681 - 1599 = 2 * 41 /\
  (* Full period modulo 1681 is 41 * 40 = 1640 = phi(1681) *)
  fib_n_mod 1640 1681 = 0 /\
  fib_n_mod 1641 1681 = 1.
Proof.
  repeat split; vm_compute; reflexivity.
Qed.
