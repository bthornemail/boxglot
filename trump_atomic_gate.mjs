// trump_atomic_gate.mjs — CARD-GAME-TRUMP-REDUCTION-001, 270° Auto-Alignment & Atomics Gate
import assert from 'node:assert/strict';

// 1. Precedence Grammar: (<=>?) => (89:;) => ({|}~) enforces octal 0..7 literals
const relBand   = ['<', '=', '>', '?']; // 60..63 (6-bit ceiling 63)
const braceBand = ['{', '|', '}', '~']; // 123..126 (7-bit ceiling 127)
assert.equal(relBand.at(-1).charCodeAt(0), 63);
assert.equal(braceBand.at(-1).charCodeAt(0) + 1, 127);

// 2. 4 Rounds x 270° = 1080° = 3 x 360° Carry Closure on Silent Trump Quadrant
const visitedDegs = new Set();
let angleDeg = 0;
for (let round = 0; round < 4; round++) {
  visitedDegs.add(angleDeg);
  angleDeg = (angleDeg + 270) % 360;
}
assert.equal(visitedDegs.size, 4); // Visits {0°, 270°, 180°, 90°}
assert.equal(angleDeg, 0);         // Exact carry closure at 4th round (1080° mod 360° === 0°)

// 3. Trump Draw (4! -> 3! * 2! = 12) & Left (-1) < Center (0) < Right (+1) Trig Assignment
const suits = ['♥', '♦', '♣', '♠'];
const jokers = ['☺', '☻']; // 2 Joker states (0x80 sync | 0x81 reverse)
const trumpTangent = suits[0]; // Excluded trump dictates tangent & holds silent quadrant
const activeTriad = suits.slice(1); // 3 active suits -> Left < 0 < Right (Cos, Hyp, Sin)

const trigBinding = {
  tangentNonce: trumpTangent,
  left:   { pos: -1, role: 'cosine',     suit: activeTriad[0] },
  center: { pos:  0, role: 'hypotenuse', suit: activeTriad[1] },
  right:  { pos:  1, role: 'sine',       suit: activeTriad[2] },
};
assert.ok(trigBinding.left.pos < trigBinding.center.pos && trigBinding.center.pos < trigBinding.right.pos);
assert.equal(activeTriad.length * jokers.length * 2, 12); // 3 suits * 2 jokers * 2 half-cycles = 12

// 4. Atomics.compareExchange 3-suit rotation + {127 <-> 63} binary gate across {0..59}
const sab = new SharedArrayBuffer(16);
const view = new Int32Array(sab);
Atomics.store(view, 0, 2);
assert.equal(Atomics.compareExchange(view, 0, 2, 1), 2);
assert.equal(Atomics.compareExchange(view, 0, 1, 0), 1);
assert.equal(Atomics.compareExchange(view, 0, 0, 2), 0);

Atomics.store(view, 1, 127);
for (let step = 0; step < 60; step++) {
  const expected = step % 2 === 0 ? 127 : 63;
  const nextVal  = step % 2 === 0 ? 63 : 127;
  if (Atomics.compareExchange(view, 1, expected, nextVal) !== expected) {
    throw '10000168100000000';
  }
}

console.log('[OK] 270°x4=1080° carry closure, Left<0<Right trig draw & Atomics {127<->63} verified');
