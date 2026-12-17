(* coq/04-execution/TrumpReduction.v *)
Require Import Coq.Arith.Arith.
Require Import Coq.Lists.List.
Import ListNotations.

Inductive Suit : Type := Hearts | Diamonds | Clubs | Spades.
Inductive Joker : Type := Sync | Reverse.

Definition all_suits : list Suit := [Hearts; Diamonds; Clubs; Spades].
Definition all_jokers : list Joker := [Sync; Reverse].

Definition suit_eqb (a b : Suit) : bool :=
  match a, b with

  | Hearts, Hearts | Diamonds, Diamonds | Clubs, Clubs | Spades, Spades => true
  | _, _ => false
  end.

(* Remove the drawn trump suit T to hold it apart as the nonce *)
Definition non_trump_suits (trump : Suit) : list Suit :=
  filter (fun s => negb (suit_eqb s trump)) all_suits.

Lemma non_trump_count : forall t : Suit,
  length (non_trump_suits t) = 3.
Proof.
  intros []; reflexivity.
Qed.

(* P0 Theorem: 4! reduces to 3! * 2! (12 states) with factor 2 from the trump/nonce split *)
Theorem trump_reduction_law : forall t : Suit,
  fact (length all_suits) =
  fact (length (non_trump_suits t)) * fact (length all_jokers) * 2.
Proof.
  intro t.
  rewrite non_trump_count.
  simpl.
  reflexivity.
Qed.

(* Direct 12-state equivalence: 3! * 2! = 12 *)
Theorem reduced_space_is_twelve : forall t : Suit,
  fact (length (non_trump_suits t)) * fact (length all_jokers) = 12.
Proof.
  intro t.
  rewrite non_trump_count.
  simpl.
  reflexivity.
Qed.
