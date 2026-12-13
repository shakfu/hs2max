# dist-lite: heap size and compile-time scaling

Measured 2026-12-11 on macOS arm64, MicroHs 0.17.8.0 (`vendor/MicroHs.ref`),
with `build/dist/hs2max-lite` from `make hs2max-lite`.

## Heap: 10M cells

MicroHs defaults to 50M cells (`HEAP_CELLS`, `src/runtime/eval.c`). The
runtime touches every cell, so each run's peak RSS is about 800 MB.
`make hs2max-lite` sets `-DHEAP_CELLS=10000000`. On the demo, peak RSS falls
from 796 MiB to 181 MiB and the time rises from 723 ms to 770 ms.
`+RTS -H<cells> -RTS` overrides the default.

Smallest heap that compiles and runs each patch, from
`python3 -I scripts/heap_scale.py build/dist/hs2max-lite WORKDIR`
(search step 0.25M cells):

| Shape | n | Source lines | Min heap | Time at 10M |
|-|-|-|-|-|
| One `do` block, a line per box | 10 | 29 | 2.50M | 0.5 s |
| | 100 | 209 | 2.75M | 2.8 s |
| | 500 | 1009 | 3.75M | 219 s |
| `do` blocks of 50 boxes | 100 | 218 | 2.75M | 1.4 s |
| | 500 | 1042 | 3.25M | 5.2 s |
| | 1000 | 2072 | 4.00M | 10.5 s |
| Boxes from a `foldM` loop | 1000 | 13 | 2.50M | 1.0 s |
| | 5000 | 13 | 2.50M | 6.3 s |
| One `gen~` box, n `cycle` terms | 200 | 12 | 2.75M | 1.3 s |

The compiler itself needs 2.5M. No case needs more than 4M, so 10M is 2.5
times the largest. Heap use never limits these patches; compile time does.

## Long `do` blocks

The heap table above predates the fix below; its time column is stock MicroHs.

With stock MicroHs a `do` block of n binds compiles in roughly n^2.7 time
(500 boxes: 219 s). A plain `IO` block of `b<k> <- pure (b<k-1> + k)` lines
shows the same growth, so the cause is MicroHs, not hs2max-lite.

A GHC-profiled build of MicroHs (`-prof`, 50 vs 300 binds) put the growth in
desugaring; type checking allocation stayed flat. Two O(n^3) terms:

- `eLet` counts a variable's uses with `freeVars`, once per bind. `freeVars`
  deletes each bound variable from the list below it, and that list holds
  every global name used further down, so one call is O(n^2).
- `substExp` renames a lambda that would capture. The desugared lambdas of
  a `do` block seem to share the name `$q1` (read from `dsEqns`, not
  traced), so substituting a bind's variable into
  the rest renames each one. The fresh name was found by trying `a0, a1, ...`
  against every variable of the body, and earlier renames had taken the low
  numbers: 288M `Ident` comparisons at 600 binds, measured with the
  `eLet` fix applied; in stock mhs the `eLet` cost hides it.

`vendor/patches/microhs-do-block.patch` counts uses directly, stopping at 2,
and takes one more than the largest `a<n>` in use. The patched compiler
reaches a fixed point: compiled by itself or by stock mhs, it writes the same
`generated/mhs.c`.

| `IO` binds | Stock | Patched |
|-|-|-|
| 100 | 725 ms | 317 ms |
| 200 | 4668 ms | 1121 ms |
| 600 | 112240 ms | 10785 ms |

hs2max-lite, `build/dist/hs2max-lite -r`, a line pair per box:

| Boxes | One `do` block | Blocks of 50 |
|-|-|-|
| 50 | 0.8 s | |
| 100 | 1.4 s | 1.1 s |
| 200 | 3.9 s | |
| 500 | 22.9 s | 3.5 s |
| 1000 | 101.9 s | 6.9 s |

The rest is O(n^2): `dsCase` and `dsEqns` collect every variable of the
remaining block (`allVarsExpr`, `allVarsBind`) to pick fresh names, at each
nested case. Removing that needs a name supply threaded through the
desugarer, which is an upstream design change.

Upstream report: [issues/microhs-do-block-desugar.md](issues/microhs-do-block-desugar.md).
