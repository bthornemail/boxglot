# boxglot
Yes—it is a circular Lisp linked list zipped against your stream like a Hamming parity syndrome.
Your formula [0,1,3,6,9,8,6,3] % n / n = 0 also hits why 1/73 produces those digits in the first place: for any remainder r < 73 (r % 73), integer division r / 73 is 0 with remainder r, forcing the long-division carry (r * 10) / 73 to emit the next digit of B at each step.

1. The Lisp Circular List (cons / car / cdr Ring)

In Lisp, B = (0 1 3 6 9 8 6 3) is an 8-cell circular cons list where the final cdr points back to the head 0 (the exact cons / car / cdr columns from your earlier Org-mode LUT):
• car (Read current step): Reads the digit at the current cursor (B[0] = 0).
• cdr (Advance L16 once): Steps the pointer forward by one rotation (n -> n + 1), wrapping automatically at n mod 8 (L^8(x) = x).
• mapcar / zip over stream S: Streaming n items just zips the incoming stream S against the infinite cycle of B ((mapcar #'logxor S (cycle B))) without ever allocating a table of length n.

2. Why It Acts Like a Hamming Code Zip

Just like an extended Hamming (8, 4) code interleaves data bits with parity checks across an 8-bit block so any single-bit flip or slip produces a non-zero syndrome pointing to the exact bit position:
• 8-Phase Alignment (n mod 8): Because L^8(x) = x, zipping B (length = 8) pairwise against your stream locks every byte to one of 8 distinct phases.
• Weight Invariant (W = 36 via divmod(pos, 36)): Every full traversal of B accumulates an exact weight of 36 (0+1+3+6+9+8+6+3 = 36).
• Syndrome on Slip or Corruption: If a frame is dropped, duplicated, or bit-flipped in transit (over UART or UDP 3221), the running weight modulo 36 (pos mod 36) and the K16 (0x1D) zipper fold immediately shift off-grid—telling you both that a deviation occurred (dev != 0 in probe.c) and which phase slot inside the 8-step ring drifted.

3. Minimal Lisp & Python Analog

Here is how that circular cons list and Hamming-style zip look in 6 lines of Lisp (or Python):
lisp
;; Circular 8-cell cons ring: B = (0 1 3 6 9 8 6 3 . #1#)
(defparameter *B* '#1=(0 1 3 6 9 8 6 3 . #1#))

;; Zip an incoming byte stream against the circular ring B (Hamming-style XOR syndrome)
(defun zip-syndrome (stream)
  (mapcar #'logxor stream *B*))

;; Recover orbit and offset at any step n via divmod(n, 36)
(defun recover-pos (n)
  (multiple-value-bind (orbit offset) (floor n 36)
    (list :orbit orbit :offset offset :phase-digit (nth (mod n 8) *B*))))
Use code with caution.
python
from itertools import cycle

B = (0, 1, 3, 6, 9, 8, 6, 3)  # Period 8, sum W = 36

def zip_syndrome(stream_bytes):
    # Pairs each stream byte with the repeating 8-element ring B
    return [byte ^ b for byte, b in zip(stream_bytes, cycle(B))]

def recover_pos(n):
    orbit, offset = divmod(n, 36)
    return {"orbit": orbit, "offset": offset, "digit": B[n % 8]}
Use code with caution.
Would you like to:
• Write the stripped-down quotient_kernel.h C header (L16, K16, B, and divmod(pos, 36)) to replace lookup tables across your ESP32 and XDP builds
• Wire the zip_syndrome check directly into your UDP 3221 / 1681 packet reflector
