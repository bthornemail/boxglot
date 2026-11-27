# Three targets, one base algorithm

`ai.coding.instructions.md` defines three **separate projects** built over the
same base algorithms. They are now three thin build scripts plus one shared
library. Existing top-level scripts were left untouched.

```
build/
  lib/base.sh        shared core (source this; enables strict mode)
  lib/dec_tables.sh  GENERATED exact luit tables (quoted here-docs)
  boardgame.sh       target 1: Dominoes | Rubik Cube | Playing Cards
  charset.sh         target 2: CharacterSetPolyglot
  storyboard.sh      target 3: Egyptian/Anatolian storyboard
  all.sh             builds all three into build/out/
  test/              render matrix, map/plain assertions, DEC/luit probes
  spa/               self-contained -Tplain SPA + embedded SVG builder
  vm/                ELF64 Unicode VM generator + inspector + SPA loader test
  out/               .dot + .plain + .svg + .gif + .imap + .cmapx + .html + .bin
```

## Run

```bash
cd /root/game/build

bash all.sh

# individual targets, write to stdout with '-' or to a file
bash boardgame.sh dominoes 3 -            | neato -n -Tsvg -o dominoes.svg
bash boardgame.sh cards    3 -
bash boardgame.sh cube     5 -
bash charset.sh   4 96 U -               | neato -n -Tsvg -o charset.svg
bash storyboard.sh 4 -
```

## What the core owns (shared by all three)

- **Six-factor strict meter** — `MIN MAX LOW HIGH OPTIMAL CURRENT(value)`.
  `METER_VAL = (MIN*LOW) + (MAX*HIGH)/(CURRENT*OPTIMAL)`; the wire token stays
  `IFS=` for the map harness, but the Bash variable is `METER_VAL` so it never
  shadows the built-in `$IFS`. Zero-basis: `MIN=0` zeroes the first term by
  design; `OPTIMAL` is clamped to `>= 1` to prevent division by zero;
  `code_guard` clamps the result to 0x00..0xFFFFFFFF. `cube_guard` (2..15).
- **Coordinate algebra** — `coords` (COL_i/ROW_i/INDEX_f), `zone_of` (C0/GL/C1/GR),
  `utf8_len`, `hex2/4/8`, `glyph_of`, `fmt_half`, `esc_var`.
- **Radix register machine** — `deg60` (60-step angular cycle), `digital_root`
  ($1..$9), `xor127`, `nxor63`, `stack_route` (2 stacks x 8 rows x 4 chars).
  `0x3F` and `0x7F` are **bitmasks**: `gcd(60,63)=3` gives a 21-slot orbit,
  `gcd(60,127)=1` gives the full 127 slots; they are not coprimality claims.
- **Geometry** — `iso_preset` (A_i/B_i/C_i page sizes from N, 72-unit lattice),
  `dot_open/close/legend/compass/frame`, `cube_specs`, `emit_cube_grid`,
  `emit_seams`.
- **ISO 2022 ranked designation lattice** — terms `$1..$N` map to orders 0..5
  (`B`, `K`, `0`, `%5`, `"4`, `>`). `dec_degree` is the **max** active order
  (a join over ranks, not a polynomial sum). `dec_eval` probes a designation
  stream through `luit` on a pty and evaluates the six-factor congregation
  only at that instant.
- **Data bridges** — `unicode_rows START END` and `charset_rows BASE COUNT`,
  both Python here-docs emitting `\037`-delimited records into Bash `read`.
  Unit Separator is used instead of tab because tab is IFS whitespace and
  collapses empty fields.

Every project supplies only a **payload callback** (`board_payload`,
`charset_payload`, `story_payload`) that sets `PAYLOAD` for a face; the grid,
seams, compass, frame and legend come from the core.

## Target specifics

| Target | Input ranges | Meter role |
|---|---|---|
| BoardGame | U+1F030..U+1F093 dominoes, U+1F0A0..U+1F0FF cards, bare cube | `CURRENT` = cube extent N |
| CharacterSetPolyglot | NRCS, CP437, ISO 646, DMCS/MCS, exact DEC Hebrew 8-bit, CP862, SI 960, C0/C1, Unicode | `CURRENT` = N; validates zone + UTF-8 against the algebra; `DEC_ORDER=5` |
| StoryBoard | 13430..1345F, 13000..1342F, 13460..143FF, 14400..1467F | `LOW`/`HIGH` = format-control and Anatolian bases; `MAX` = 0xFFFFFFFF |

`⌘` marks one of the 12 ISO 646 national slots; `◆` marks one of the 8 German
NRCS overrides. `H8` is the **exact** DEC Hebrew 8-bit column generated from
`luit -show-builtin iso8859-8` (0xE0..0xFA = ALEF..TAW, 0xFD/0xFE = LRM/RLM);
CP862 is kept only as a diff column. `MCS` is the DMCS/MCS column.

## Headless render matrix (GIF + IMAP + CMAPX)

One DOT stream is emitted once and fanned out with `tee` and process
substitution to three Graphviz renderers. The same six-factor mêtron is read
from a quoted here-doc (or piped in with `-- stdin`) and injected into the
target, so the legend tooltip, the layout assertions and the HTML harness all
report identical factors.

```bash
cd /root/game/build
bash test/render_matrix.sh charset 64 4 B out matrix_charset
printf '0 4294967295 67968 68000 5 1\n' \
  | bash test/render_matrix.sh charset 64 4 B out matrix_stdin stdin
bash test/render_matrix.sh boardgame dominoes 3 - out matrix_dominoes
bash test/render_matrix.sh storyboard ignored 4 - out matrix_storyboard
```

Outputs per run: `.dot`, `.plain` (Graphviz positional line protocol), `.svg`,
`.gif`, `.imap` (server-side map), `.cmapx` (client-side map), a static `.html`
page and a copied `sliderule.html`. `test/check_map.py` parses the IMAP
rectangles and asserts:

- one area per URL-bearing DOT node (every grid cell plus the legend),
- zero overlapping rectangles,
- all rectangles inside the page,
- hrefs of the form `#U_0_0` / `#legend`,
- a single uniform x-pitch (144 pt after the pin-coordinate fix),
- a meter string embedded in the legend tooltip.

`test/check_plain.py` also parses `-Tplain` and asserts every IMAP-linked node
exists in the positional stream, with a nonzero 2.0-inch (144 pt) x/y pitch.

## Serverless `-Tplain` SPA

```bash
cd /root/game/build
bash spa/make_spa.sh          # embed images/*.svg into spa/sliderule.html
bash test/render_matrix.sh charset 224 4 B out matrix_charset
# open out/matrix_charset.html, then click "open -Tplain SPA"
# or: cd out && python3 -m http.server 8080 -> /sliderule.html
```

`spa/sliderule.html` is a single file with no external JS, CSS or `fetch()`.
It embeds `state.svg`, `frames.svg`, `coxeter-plane.svg` and `step.svg`, parses
`neato -n -Tplain`, converts inches to points with `UPT=72`, flips Graphviz's
bottom-left Y origin for screen coordinates, and builds a `<map>` overlay.

Controls: click a node to paint it, `[1-6]` pick a color, `[f/F]` permute all
node fills CW/CCW (lossless swap-style rotation), `[←/→]` undo/redo, and
`Export .gv` downloads a new DOT file with pinned `pos="X,Y!"` coordinates
recomputed as `(plain.x - graph.w/2)*72`, `(plain.y - graph.h/2)*72`.

The generated `.html` links directly to `.plain`, `.svg` and the SPA.
`serve_check.sh` now also fetches the SPA and the `.plain` file.

## Data-only ELF64 Unicode VM image

```bash
cd /root/game/build
bash vm/build_vm.sh                       # -> out/unicode_vm.bin + .map (also in all.sh)
python3 vm/inspect_vm.py out/unicode_vm.bin --map out/unicode_vm.map --json
node vm/test_spa_loader.js                # drive the SPA loader against the binary
```

The image is exactly **8,192 bytes (65,536 bits)** with a self-describing
`\037`-delimited `.map` segment table and SHA256. It is a **data-only ELF64
container**: `e_type=ET_REL` and `e_machine=EM_NONE`, because `0x0300` holds
UTF-32LE VM opcodes, not x86-64 instructions — the image is not natively
executable. radare2 is not installed, so `inspect_vm.py` is the headless
replacement; its `--json` mode emits the same record a browser would decode.

| Offset | Size | Segment |
|---:|---:|---|
| `0x0000` | 64 B | ELF64 header, ET_REL/EM_NONE, VM entry `0x0300`, `phoff=0x0040` |
| `0x0040` | 56 B | `PT_LOAD` mapping all 8 KB RWX |
| `0x0078` | 8 B | `[Head\|TailA,TailB]=8\|8,4`, ECC 3b, tap 5b, masks `0x3F`/`0x7F`, cycle 60 |
| `0x0080` | 128 B | Phoenician `U+10900..U+1091F` × 32 UTF-32LE |
| `0x0100` | 128 B | Meroitic Hieroglyphs `U+10980..U+1099F` × 32 |
| `0x0180` | 384 B | Meroitic Cursive `U+109A0..U+109FF` × 96 |
| `0x0300` | 192 B | Egyptian format controls `U+13430..U+1345F` × 48 |
| `0x03C0` | 32 B | 16×16 Thue–Morse XOR parity frame (256 bits) |
| `0x03E0` | 7,136 B | deterministic 16-bit cross-section scratch field |

The SPA's **Load VM .bin** input reads the image via `arrayBuffer()`, verifies
the ELF magic / `PT_LOAD` / triangulation, decodes all four UTF-32LE ranges,
renders the 256 parity cells in-page (green set, orange clear), and offers
**Export .bin** to round-trip the exact bytes back to disk. `serve_check.sh`
fetches `unicode_vm.bin` and asserts it is 8,192 bytes.

### Why `<<< EOF > (...)` fails

All Bash redirections are parsed left-to-right at the same precedence.
`<<< EOF` passes the literal three-character word `EOF`, not a multi-line
here-doc; use `<<'EOF'` for records. Multiple input redirections replace each
other, so put the meter read in its own command. Inline `IFS=... read ...`
scopes `IFS` to that one read and never mutates the script's global `IFS`.

Pinned DOT positions are in **points**, not inches. `pos="-504,-360..."` with
`node [width=2]` means 144 pt pitch at 72 DPI; using inches there produced
140 px rectangles that overlapped. `GRID_SCALE` changes the lattice pitch and
the ISO frame together; override it with `GRID_SCALE=3` for larger maps.

## DEC family test bench

`luit`, `xterm`, `vttest` and `xvfb` are installed. Two complementary paths:

```bash
# 1. Headless: generate exact tables + diff DEC Hebrew 8-bit vs CP862 / hebrew-7
bash test/dec_diff.sh
bash test/dec_probe.sh

# 2. Interactive VT420: Menu 3 -> NRCS / Special Graphics / Technical / shifts
bash test/vttest.sh          # uses xvfb-run -a when DISPLAY is unset
```

`dec_diff.sh` writes `lib/dec_tables.sh` from `luit -show-builtin iso8859-8`,
`dec-special`, `dec-technical` and `luit -show-iconv CP862`. The generated file
is checked in, so normal builds need no luit. It proves the Hebrew letter
sequence is identical in DEC 8-bit (0xE0..0xFA), CP862 (0x80..0x9A) and SI 960
7-bit (0x60..0x7A), with a +0x60 byte offset, and flags the 32 overlapping
slots where the scalar values diverge.

`dec_probe.sh` drives real ISO 2022 streams (`ESC ( 0`, `ESC ) " 4`, SO/SI,
`ESC ( >`) through luit on a pty and asserts the ranked-lattice degree and
codepoint congregation, e.g. `lqwqk -> U+250C,U+2500,U+252C,U+2500,U+2510`
at order 2, or `0xE0..0xFA -> U+05D0..U+05EA` at order 4.

## Extending one target without touching the others

Add a function or field to `lib/base.sh` only when all three need it; otherwise
edit the target script. The 160-slot register bank (32 Phoenician +
32 Meroitic Hieroglyphs + 96 Meroitic Cursive, U+10900..109FF) already fits
the core via
`unicode_rows`, and the 160-glyph positional-parameter loader is the same
`set --` + here-string pattern used by `cube_specs`.

## Vocabulary (exact terms)

| Avoid | Use |
|---|---|
| "zero polynomial" | ISO 2022 ranked designation lattice; degree = max active order |
| `IFS` as a stored variable | `METER_VAL`; `IFS=` only as the map wire token |
| "Phoenician → ASCII inheritance" | 160-slot register bank (32 + 32 + 96), chosen for block sizes |
| "moduli 63/127" | 6-bit / 7-bit masks `& 0x3F` / `& 0x7F`; deg60 is a separate cycle |
| "ELF64 executable" | data-only ELF64 container (ET_REL / EM_NONE) |

The 5T/6T/8T/10T transistor ladder is a hardware *metaphor* for width
thresholds, not a field name or encoding constant. The operative rule is:
nibbles are the unit, bytes are the space, bits are the boolean substrate.
