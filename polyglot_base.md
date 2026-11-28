# Polyglotter — algorithmic base model / build structure

`polyglot_base.sh` is the base layer for the storyboard in `polyglotter.md`.
It emits a pinned-coordinate Graphviz (`neato -n`) cube net from a data-driven
decode table. Everything is generated; nothing is hand-written per cell.

## 1. Run it

```bash
cd /root/game

# Your cross-section: Head NRCS||UNICODE on Bb, tail encodings around the net
./polyglot_base.sh 4 0   polyglot B | neato -n -Tsvg -o base_4x4_c0.svg
./polyglot_base.sh 4 96  polyglot B | neato -n -Tsvg -o base_4x4_0x60.svg

# Earlier storyboard: head on Uu instead
./polyglot_base.sh 4 96  polyglot U | neato -n -Tsvg -o head_u_0x60.svg

# Bare cube coordinates, no encoding payloads
./polyglot_base.sh 3 0   cube     B | neato -n -Tsvg -o cube_bare.svg
```

Args: `<N:2..16> [base_offset:0..255] [polyglot|cube] [head_face:U|B]`.
`N=4` is one 16-cell nibble block; `N=8` is a half page; `N=16` is the full
0x00–0xFF page (wrap-around clamps via `& 0xFF`).

## 2. Build layers — which shell idiom does what

| Layer | Idiom | Why |
|---|---|---|
| DOT skeleton (`graph {`, `charset=`, seams tail, `}`) | `<<'DOTHEAD'`, `<<'DOTFRAME'`, `<<'DOTSEAMS'`, `<<'DOTFOOT'` | Quoted delimiter = zero expansion. Literal `$`, `\n`, `*`, hex stay byte-exact. |
| Header, legend, compass nodes | `<<EOF` / `<<DOTHEAD` | Open delimiter = `${CW}`, `${N}`, `$(printf ...)` expand into the template. |
| ISO preset, compass anchors | `IFS=: read ... <<< "$iso"` and `read ... <<< "$(awk ...)"` | Here-string parses **one** record into named fields. |
| Face registry | `for spec in "$@"; do IFS=: read -r ... <<< "$spec"` | `set --` acts as the array; each `Face:bx:by:color:fg` record is split by a here-string — the pattern already used in `dali_cube.sh`. |
| Decode table | `python3 - ... <<'PY'` then `while ... done <<< "$decoded"` | Here-doc embeds the codec algorithm; here-string bridges all 19 fields back into Bash arrays in one pass. |
| Cells and edges | `printf` only | No per-cell heredoc forks; exact DOT escaping via `esc_var` (no subshell). |

**Important distinction:** `cat <<< EOF` is *not* a here-doc. It is a here-string
containing the single word `EOF`. That is the bug in `charset.sh` — it wrote a
file containing only `EOF` (exit 127: each following table line was executed as
a command). Multi-line data requires `cat <<'EOF' ... EOF`; one record requires
`<<< "$record"`. Records are joined with ASCII Unit Separator `\037`, not tab,
because tab is IFS whitespace and collapses empty fields.

## 3. The model (all algebra lives at the top of the script)

- **Coordinate:** `COL_i = b >> 4`, `ROW_i = b & 0x0F`, `INDEX_f = (COL_i << 4) | ROW_i`.
  `N` is the side length of one face; `b = (BASE + r*N + c) & 0xFF`.
- **Page scaling:** `A_i` = 7-bit = 1 A page, `B_i` = 8-bit = 2 A pages,
  `C_i` = 16-bit = 4 A pages. One A page = 72 units at `dpi=72`; ISO sizes
  (`C_i > B_i > A_i`) are selected by `N` and parsed from a colon record.
- **Zones:** `C0 <= 0x1F`, `GL <= 0x7F`, `C1 <= 0x9F`, `GR` otherwise.
  CP437 makes C0 self-describing; `$IFS` tags at `0x09 HT`, `0x0A LF`,
  `0x0D CR`, `0x20 SP` highlight on `Ff`.
- **Mutation:** `KNOT` = the 12 national slots (`0x23,0x24,0x40,0x5B–0x5E,0x60,
  0x7B–0x7E`); `DELTA` = the 8 actually overridden in German NRCS. `⌘` marks a
  national slot, `◆` marks a DE delta. Highlighted on the head and `Rr` faces.
- **UTF-8 breakpoint:** `1B <= 0x7F`, `2B <= 0x7FF`, `3B <= 0xFFFF`, `4B` else.
  Each face projects the scalar of the glyph it actually displays, so
  `0x40 → § U+00A7 (2B) ⌘` and CP869 box drawing at `0xC4 → U+2500 (3B)`.
- **Face roles:** head face (`B` default, `U` optional) shows `NRCS||UNICODE`;
  the other of `{U,B}` is the C0/C1 binary-zone bridge; `Ll`=SI 960, `Ff`=CP437,
  `Rr`=ISO 646 / DEC NRCS, `Dd`=CP869. All six are one-line changes in the
  `set --` registry.

## 4. Decode record schema (19 fields, `\037`-delimited)

```
b hex zone a0 a1 a2 a3 g437 cp0 u0 cp1 u1 cp2 u2 cp3 u3 knot delta ifs
```

`a0`=ASCII, `a1`=NRCS(DE), `a2`=SI 960, `a3`=CP869 high half (`b|0x80`),
`g437`=CP437 (including C0 glyphs). `cpN`/`uN` are the Unicode scalar and UTF-8
byte length for planes `437, NRCS, SI960, CP869` respectively. Stored into
`R_*[b]` arrays keyed by byte value; `R_KNOT`/`R_DELTA`/`R_IFS` drive highlighting.

## 5. Next algorithmic steps (each is a small edit, not a rewrite)

1. **Full mutation diff** — compare `R_CP0..R_CP3` per cell and emit only cells
   where `len(set(...)) > 1`; add a `--mutations-only` flag to the registry loop.
2. **More national variants** — add `a1_UK, a1_FR, a1_CH, a1_NL, a1_FI` fields in
   the Python here-doc (the 12 `KNOT` coordinates are shared), then a variant
   selector. Swiss is the one that actually moves `0x5B..0x5F`.
3. **Move notation** — port the `([1-9]*)?([FURBLDfurbl])(w)?([2'])?` regex and
   `penwidth` highlighting from `dali_iso_compass.sh` into the emitter; it is a
   here-string `read` away from the existing `spec` parser.
4. **Inter-face fold seams for all depths** — the `DOTSEAMS` loop already has
   the port syntax; extend it with depth `DEPTH_C` rings.
5. **CP437 charmap as data** — replace the Python `cp437` codec call with your
   `charset.sh` table converted to a quoted here-doc and parsed by here-strings;
   that makes the model fully self-describing without Python codecs.

## 6. Notes

- Graphviz may print `node ... size too small for label`. Expected: nodes are
  pinned 1.0 unit apart on the 72-unit lattice while labels carry U+XXXX/nB.
  Rendering still succeeds; use `cube` mode or drop the scalar suffix if you
  want a silent render.
- `polyglot_dump.py` remains the plain-text mutation inspector; this script is
  the DOT/geometry side of the same model.
