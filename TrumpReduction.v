(* TrumpReduction.v — P0 Proof for CARD-GAME-TRUMP-REDUCTION-001 & 270-Degree Carry Closure *)
From Coq Require Import Arith NArith ZArith Lia.

Theorem trump_reduction_exact :
  fact 4 = 24 /\
  fact 3 * fact 2 = 12 /\
  fact 4 = fact 3 * fact 2 * 2 /\
  3 + 1 = 4.
Proof.
  repeat split; reflexivity.
Qed.

Theorem precedence_octal_boundaries :
  59 + 1 = 60 /\
  63 = 2 ^ 6 - 1 /\
  126 + 1 = 127 /\
  127 = 2 ^ 7 - 1 /\
  127 - 63 = 64.
Proof.
  repeat split; reflexivity.
Qed.

Theorem rotation_270_four_round_closure :
  4 * 270 = 3 * 360 /\
  (270 * 1) mod 360 = 270 /\
  (270 * 2) mod 360 = 180 /\
  (270 * 3) mod 360 = 90 /\
  (270 * 4) mod 360 = 0.
Proof.
  repeat split; reflexivity.
Qed.
