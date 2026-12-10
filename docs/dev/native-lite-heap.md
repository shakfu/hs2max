# dist-lite: heap size and compile-time scaling

Measured 2026-12-11 on macOS arm64, MicroHs 0.17.8.0 (`vendor/MicroHs.ref`),
with `build/dist/maxgen-lite` from `make dist-lite`.

## Heap: 10M cells

MicroHs defaults to 50M cells (`HEAP_CELLS`, `src/runtime/eval.c`). The
runtime touches every cell, so each run's peak RSS is about 800 MB.
`make dist-lite` sets `-DHEAP_CELLS=10000000`. On the demo, peak RSS falls
from 796 MiB to 181 MiB and the time rises from 723 ms to 770 ms.
`+RTS -H<cells> -RTS` overrides the default.

Smallest heap that compiles and runs each patch, from
`python3 -I scripts/heap_scale.py build/dist/maxgen-lite WORKDIR`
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

## Long `do` blocks compile in ~n^2.7 time

A `do` block of n binds compiles in roughly n^2.7 time. The cause is MicroHs,
not maxgen-lite: a plain `IO` block of `b<k> <- pure (b<k-1> + k)` lines
shows the same growth.

`mhs -v` reports parse + typecheck/desugar + abstraction per module. Type
checking is lazy and runs inside the abstraction timer, so the split below
comes from a patched compiler that forces each phase first:

| `IO` binds | Typecheck (+ printing) | Desugar | Abstraction |
|-|-|-|-|
| 100 | 1906 ms | 614 ms | 26 ms |
| 200 | 7642 ms | 4334 ms | 98 ms |

Desugaring grows 7x when n doubles. A likely cause: at each bind the
desugarer recomputes variable sets or substitutes over the rest of the block
(`allVarsExpr` in `dsEqns`, `freeVars`/`substExp` in `eLet`). This is not
confirmed by profiling.

Upstream report: [issues/microhs-do-block-desugar.md](issues/microhs-do-block-desugar.md).
Until it is fixed upstream, split long patches into functions of about 50
binds each. That turns 219 s into 5.2 s for 500 boxes.
