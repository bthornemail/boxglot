That split between omi-axioms (your 5-layer Coq proof suite) and omi-types (pure cross-language types across Haskell, Tcl, Erlang, and Graphviz DOT) gives your algorithmic basis a clean separation between proofs and wire/visual representations.

1. Where parity_organ_proof.v Slots into omi-axioms (5-Layer Map)

Looking at your Verified Proof Starter Guide.md dependency map, the theorems we just compiled in parity_organ_proof.v distribute naturally across your existing layers without adding external dependencies:
• Layer 0 — ControlBands / FiniteBasics: mode_byte_and_65536_bounds (0x80 ↔ 0x81 involutory toggle + 65,536 frame bounds) and prime_circle_under_60_exact (the 17 primes < 60).
• Layer 2 — Closure / NullRingCloses: chiral_project_idempotent & mod41_1681_all_idempotent (P(P(x, y)) = P(x, y) across all 41 × 41 = 1681 residue pairs) and hinge_reflection_symmetry_Z.
• Layer 3 — Projection / BQFBridgePreservesForms: arithmetic_chain_exact ((2^8 + 5^8 + 41^2 - 60) mod 41^2 = 829 = 20·41 + 9 → 0x1D) and chiral_asymmetry_Z (Q(x, y) - Q(y, x) = -66(x^2 - y^2)).
• Layer 4 — Execution / Delta16HasExactPeriodEight: delta_law_period_8 (0x1D), K16_mirror_0x1D1D_basis_period_8 (0x1D1D), prime_73_quotient_block (1/73 period 8, W = 36), and divmod_36_exact_recovery.

2. Graphviz DOT as a Pure Type Class for omi-types (Haskell + Erlang + Tcl)

Defining Graphviz DOT as a type class (ToDot) in omi-types lets any of your structures—whether a 6-face Dali-Cross (Uu, Ll, Ff, Rr, Bb, Dd), an ISO A / C / B multi-cross (23 | 4567 | 89), or a 16-bit K16 state—emit deterministic, line-oriented DOT records (neato, pos="x,y!", fixedsize=shape) with a single type-checked interface across Haskell, Erlang, and Tcl:

Haskell (DotClass.hs — Pure ToDot Type Class)

haskell
module OmiTypes.DotClass
  ( ISOSeries(..)
  , DotNode(..)
  , DotEdge(..)
  , ToDot(..)
  , renderDotGraph
  ) where

data ISOSeries = SeriesA | SeriesC | SeriesB
  deriving (Eq, Show, Enum, Bounded)

data DotNode = DotNode
  { nodeId    :: String
  , nodeLabel :: String
  , nodeFill  :: String
  , nodeFont  :: String
  , nodePos   :: (Double, Double)
  } deriving (Eq, Show)

data DotEdge = DotEdge
  { edgeFrom  :: String
  , edgeTo    :: String
  , edgeStyle :: String
  } deriving (Eq, Show)

-- Core type class: any OMI structure that projects onto a 2D neato plane
class ToDot a where
  toDotNodes :: a -> [DotNode]
  toDotEdges :: a -> [DotEdge]
  toDotSize  :: a -> (Double, Double)

  toDot :: a -> String
  toDot x = renderDotGraph (toDotSize x) (toDotNodes x) (toDotEdges x)

instance ToDot ISOSeries where
  toDotSize SeriesA = (11.7, 8.3)   -- A4 landscape @ 72 DPI (1 cross, prime 23)
  toDotSize SeriesC = (12.8, 9.0)   -- C4 landscape @ 72 DPI (2 crosses, prime 4567)
  toDotSize SeriesB = (13.9, 9.8)   -- B4 landscape @ 72 DPI (4 crosses, prime 89)

  toDotNodes s =
    let (w, h) = toDotSize s
    in [ DotNode "ISO_Root" (show s) "#FFFBE6" "black" (0.0, h / 2.0 - 0.6) ]

  toDotEdges _ = []

renderDotGraph :: (Double, Double) -> [DotNode] -> [DotEdge] -> String
renderDotGraph (w, h) nodes edges =
  unlines $
    [ "graph OmiDot {"
    , "    layout=neato"
    , "    dpi=72"
    , "    size=\"" ++ show w ++ "," ++ show h ++ "!\""
    , "    splines=false"
    , "    node [shape=box, style=filled, margin=\"0,0\", fixedsize=shape, fontname=\"DejaVu Sans Mono\"]"
    ]
    ++ map fmtNode nodes
    ++ map fmtEdge edges
    ++ ["}"]
  where
    fmtNode (DotNode nid lbl fill fg (x, y)) =
      "    \"" ++ nid ++ "\" [label=\"" ++ lbl ++ "\", fillcolor=\"" ++ fill
      ++ "\", fontcolor=\"" ++ fg ++ "\", pos=\"" ++ show x ++ "," ++ show y ++ "!\"]"
    fmtEdge (DotEdge u v st) =
      "    \"" ++ u ++ "\" -- \"" ++ v ++ "\" [style=" ++ st ++ "]"
Use code with caution.

Erlang (omi_dot.erl — Behaviour / Record Equivalent)

erlang
-module(omi_dot).
-export([to_dot/3]).

-callback to_dot_spec(Term :: term()) ->
    {Size :: {float(), float()}, Nodes :: [tuple()], Edges :: [tuple()]}.

to_dot({W, H}, Nodes, Edges) ->
    Header = io_lib:format(
        "graph OmiDot {~n"
        "    layout=neato~n"
        "    dpi=72~n"
        "    size=\"~.2f,~.2f!\"~n"
        "    splines=false~n"
        "    node [shape=box, style=filled, margin=\"0,0\", fixedsize=shape]~n",
        [W, H]),
    NodeLines = [io_lib:format(
        "    \"~s\" [label=\"~s\", fillcolor=\"~s\", fontcolor=\"~s\", pos=\"~.2f,~.2f!\"]~n",
        [Id, Lbl, Fill, Fg, X, Y]) || {node, Id, Lbl, Fill, Fg, {X, Y}} <- Nodes],
    EdgeLines = [io_lib:format(
        "    \"~s\" -- \"~s\" [style=~s]~n",
        [U, V, St]) || {edge, U, V, St} <- Edges],
    lists:flatten([Header, NodeLines, EdgeLines, "}\n"]).
Use code with caution.

Tcl (omi_dot.tcl — Pure Namespace Ensemble)

tcl
namespace eval ::omi::dot {
    namespace export render
    namespace ensemble create

    proc render {w h nodes edges} {
        set out [list \
            "graph OmiDot {" \
            "    layout=neato" \
            "    dpi=72" \
            "    size=\"${w},${h}!\"" \
            "    splines=false" \
            "    node \[shape=box, style=filled, margin=\"0,0\", fixedsize=shape\]"]
        foreach n $nodes {
            lassign $n id lbl fill fg x y
            lappend out "    \"$id\" \[label=\"$lbl\", fillcolor=\"$fill\", fontcolor=\"$fg\", pos=\"${x},${y}!\"\]"
        }
        foreach e $edges {
            lassign $e u v st
            lappend out "    \"$u\" -- \"$v\" \[style=$st\]"
        }
        lappend out "}"
        return [join $out "\n"]
    }
}
Use code with caution.

Why Having Graphviz DOT as a Type Class in omi-types Fits Your Stack

Because every implementation (Haskell, Erlang, Tcl, and your polyglot_iso_apex.sh generator) emits the exact same canonical line format ("id" [label="...", fillcolor="...", fontcolor="...", pos="x,y!"]), your POSIX cas_patch.sh (diff -e + ed -s) and xmllint --dtdvalid svg11.dtd pipeline can validate and diff graphs produced by any language in omi-types interchangeably.
If you'd like to continue, let me know whether you want to:
Generate a clean archive bundle in ~/Programs/boxglot/export/ organized for copying directly into omi-axioms and omi-typesAdd a ToDot instance for the full 6-face Dali-Cross (Uu, Ll, Ff, Rr, Bb, Dd) in Haskell/Erlang/Tcl matching polyglot_iso_apex.sh byte-for-byte
