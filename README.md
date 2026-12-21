# Boxglot / Parity Organ — Minimal Quotient Architecture

A deterministic, zero-table state machine spanning **formal Coq proofs**, **ESP32-S3 register firmware**, **eBPF XDP wire reflection**, an **in-stream Base-36 (`/[A-Z0-9]/g`) algorithmic modem**, and an **HTTP/1.1 `404` content-negotiating agent & SVG 1.1 multi-cross server**.

---

## 1. The Minimal Quotient Kernel

Everything in the repository reduces without loss to one 16-bit step law and four non-arbitrary choices:

```c
K16(x) = (rotl16(x, 1) ^ rotl16(x, 3) ^ rotr16(x, 2) ^ C) & 0xFFFF
```

1. **Rotations (`rotl16` / `rotr16`):** Bijective bit permutations (zero information loss).
2. **XOR (`^`):** Linear over $\mathbb{F}_2^{16}$ and self-inverting.
3. **Constant (`C = 0x1D`):** Breaks the trivial $0 \to 0$ fixed point, derived directly from the field boundary:
   $$(2^8 + 5^8 + 41^2 - 60) \bmod 41^2 = 829 = 20 \cdot 41 + 9 \implies 20 + 9 = 29 = \mathbf{0x1D}$$
4. **Width Mask (`& 0xFFFF`):** Bounds state space to $2^{16} = 65,536$ frames.

### Forced Mathematical Consequences
* **Linear Period = 8:** The linear operator $L_{16}(x) = \text{rotl}_{16}(x,1) \oplus \text{rotl}_{16}(x,3) \oplus \text{rotr}_{16}(x,2)$ satisfies $L_{16}^8(x) = x$ for all $x \in [0, 65535]$.
* **Smallest Period-8 Decimal Prime (`73`):** $1/73 = 0.\overline{01369863}$ yields the 8-element circular ring $B = [0, 1, 3, 6, 9, 8, 6, 3]$ with total weight $W = \sum B = \mathbf{36} = 6^2$.
* **Lossless Orbit & Offset Recovery:** Any arbitrary `0n` BigInt position decomposes via `divmod(pos, 36n)` into `(orbit, offset)`, mapping `offset` ($0..35$) 1-to-1 onto the 36-character `/[0-9A-Z]/` alphabet.

---

## 2. Repository Map

| File | Layer | Role |
| :--- | :--- | :--- |
| `parity_organ_proof.v` | Formal Verification | Coq proofs (`parity_organ_proof.vo`) covering all 8 core theorems with zero axioms/admits. |
| `include/parity_core.h` | Shared C Header | Register-only `parity3`, `K16` (`0x1D`), `parity_cycle_step` (`0x69`), and chiral BQF. |
| `esp32/main/probe.c` | Embedded Firmware | ESP32-S3 (`xtensa-lx6`, `memory=none`) 128-step parity sensor & UART0 responder. |
| `xdp/parity_udp_3221_xdp.c` | Kernel Wire Plane | eBPF XDP reflector pivoting octal-read `UDP 3221` (`0o3221`) $\to$ `UDP 1681` ($41^2$). |
| `modem_36.mjs` | Algorithmic Modem | Bidirectional `/[A-Z0-9]/g` ($W=36$) carrier encoder/decoder with 4-nibble `K16` headers. |
| `broker_3221.mjs` | Shard Proxy Broker | Stateful `-4` (`0000..9999` shard) + `+12` (`168100000000` fiber) UDP proxy with $n-1$ reset carry. |
| `modem_broker_adapter.mjs` | Modem $\leftrightarrow$ UDP Bridge | Modulates natural-language commands into 28-byte BCD packets for `broker_3221.mjs`. |
| `http_404_organ.mjs` | HTTP/1.1 Agent Surface | Content-negotiating `404` / `300` / `304` / `307` server + live `/ISO` & `/CAS` endpoints. |
| `polyglot_iso_apex.sh` | Multi-Cross Generator | Generates `A` (1 cross, `23`), `C` (2 crosses, `4567`), and `B` (4 crosses, `89`) 6-charset DOT/SVG nets. |
| `cas_patch.sh` | Atomic Shell CAS | POSIX `/bin/sh` wrapper using `diff` and `ed -s` for reversible, idempotent `A ↔ C ↔ B` swaps. |
| `Makefile` | Unified Build & Test | Single-command verification (`make check`) across Coq, C/XDP, Node modem, CAS, and SVG 1.1. |

---

## 3. Machine-Checked Coq Theorems (`parity_organ_proof.v`)

1. **`arithmetic_chain_exact`:** Proves $(2^8 + 5^8 + 41^2 - 60) \bmod 41^2 = 829 = 20 \cdot 41 + 9$ and $20 + 9 = \mathbf{0x1D}$.
2. **`chiral_asymmetry_Z` & `diagonal_prime_locus`:** Proves $Q(x,y) - Q(y,x) = -66(x^2 - y^2)$ for $Q(x,y) = 23x^2 + 4567xy + 89y^2$, with prime diagonal locus $Q(x,x) = 4679x^2$.
3. **`chiral_project_idempotent` & `mod41_1681_all_idempotent`:** Proves $P(P(S)) = P(S)$ for all $(x,y) \in \mathbb{N}^2$ and exhaustively across all $41 \times 41 = 1681$ residue pairs.
4. **`carry_ladder_80_81_82` & `hinge_reflection_symmetry_Z`:** Proves `10000168099999999 + 1 = 10000168100000000`, `23456789 + 76543210 = 99999999`, and $\pm k$ reflection symmetry around the `1681` hinge.
5. **`mode_byte_and_65536_bounds`:** Proves `0x80 ↔ 0x81` is an involutory single-bit LSB toggle preserving bit 7, bounded within $2^{16} = 65,536$.
6. **`K16_zero_is_0x1D` & `parity3_seed60_octet_0x69`:** Proves $K_{16}(0) = \mathbf{0x1D}$ and `SEED = 60` packs the invariant octet **`0x69`**.
7. **`prime_circle_under_60_exact`:** Proves measurement-time filtering of `0..59` yields the exact **17 primes** (`[2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59]`).
8. **`L16_period_8_all_16bit`, `prime_73_quotient_block`, & `divmod_36_exact_recovery`:** Proves $L_{16}^8(x) = x$ for all $x < 65536$, $73 \mid (10^8 - 1)$ with $W = 36$, and lossless `divmod(pos, 36)` recovery.

---

## 4. HTTP/1.1 Agent & Multi-Cross Routes (`http_404_organ.mjs`)

Start the UDP broker and HTTP/1.1 negotiation server:

```bash
node broker_3221.mjs &
node http_404_organ.mjs
```

| Method & Path | Status | Content Negotiation / Behavior |
| :--- | :--- | :--- |
| `GET /` | `300 Multiple Choices` | Lists available endpoints and emits `218 This is fine` departure. |
| `GET /atom/<8..f>` | `307 Temporary Redirect` | Redirects high nibbles to their dual `/atom/<a ^ 15>`. |
| `GET /ISO/<A\|C\|B>/<0..10>/<1..16>` | `200 OK` | Renders `A` (1 cross), `C` (2 crosses), or `B` (4 crosses = 256B) as `image/svg+xml` or DOT (`?format=dot`). |
| `GET /CAS/<EXP>/<TGT>/<0..10>/<1..16>` | `200 OK` / `409 Conflict` | Applies atomic `diff` + `ed` state swap; pass `?delta=1` for raw `diff -n` RCS run-length clues. |
| `GET /<any/unknown/path>` | `404 Not Found` / `304` | Modulates URL path via Base-36 modem $\to$ `UDP 3221 → 1681`, returning JSON, plain text, or interactive HTML. |

---

## 5. Quickstart & Verification (`make check`)

Run the entire end-to-end verification suite from the repository root:

```bash
make check
```

This single command:
1. Compiles and verifies all 8 theorems in `parity_organ_proof.v` (`coqc`).
2. Builds host C (`parity_organ_userspace`) and eBPF XDP (`parity_udp_3221_xdp.o`) targets if sources/toolchains are present.
3. Runs bidirectional Base-36 + `K16` (`0x1D`) modulation/demodulation checks (`node modem_36.mjs`).
4. Executes a full reversible `A4 → C4 → B4 → C4 → A4` + idempotent lock round-trip via `cas_patch.sh` and asserts byte-for-byte identity (`diff -s`).
5. Renders a multi-cross `B4` SVG 1.1 diagram via `neato` (and validates against `svg11.dtd` if `xmllint` is installed).
