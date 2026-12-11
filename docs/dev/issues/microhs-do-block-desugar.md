# MicroHs: a long `do` block compiles in O(n^3) time, in desugaring

Upstream: filed as https://github.com/augustss/MicroHs/issues/588.

Version: MicroHs 0.17.8.0, commit `36905b932e77650309fefd09f3b1caef0e43316b`,
macOS arm64.

## Reproduction

No packages are needed. `gen.sh N` writes `DoN.hs`, a `do` block of N binds:

```sh
n=$1; { echo "module Main (main) where"; echo "main :: IO ()"; echo "main = do"; echo "  b0 <- pure (0 :: Int)"
for k in $(seq 1 $((n-1))); do echo "  b$k <- pure (b$((k-1)) + $k)"; done; echo "  print b$((n-1))"; } > Do$n.hs
```

```text
sh gen.sh 200 && mhs -v Do200.hs -oDo200
```

## Measurements

`mhs -v`, the `importing done DoN.hs` line (parse + typecheck/desugar + abstraction):

| Binds | Total | Ratio to previous |
|-|-|-|
| 50 | 135 ms (6 + 0 + 129) | |
| 100 | 689 ms (12 + 0 + 677) | 5.1x |
| 200 | 4462 ms (25 + 0 + 4437) | 6.5x |
| 400 | 33430 ms (51 + 0 + 33379) | 7.5x |

## Cause

Found with a GHC-profiled build (`-prof -fprof-auto`), comparing 50, 300 and
600 binds. Type checking allocation stays flat; desugaring holds the growth.
Two terms are O(n^3). The percentages below are of the whole run, which
also compiles about 125 base modules.

1. `eLet` (`src/MicroHs/Desugar.hs`) decides between dropping, substituting
   and binding with `filter (== i) (freeVars b)`. `freeVars` deletes each
   bound variable from the list of free variables below it. In a `do` block
   that list holds every global name used further down (`>>=`, dictionaries,
   `pure`), so one call on the rest of the block is O(n^2). `eLet` runs once
   per bind. At 300 binds: 54M `deleteAllBy` calls, 38% of allocation.

2. `substExp` (`src/MicroHs/Exp.hs`) renames a lambda that would capture.
   Each bind's lambda seems to be desugared as `\$q1 -> ...`: `dsEqns` picks
   `newVars "$q"` against the source, which has no `$q` names. This is read
   from the code; the profile confirms the renames, not the name.
   Substituting a bind variable (`b5 := $q1`) into the rest then renames
   every inner lambda. The new name comes from trying `a0, a1, ...` against
   all variables of the body, and the earlier renames have taken the low
   numbers. At 600 binds, with fix 1 applied: 8655 renames, 288M `Ident`
   comparisons, 29% of time. In stock mhs the `eLet` cost hides this one.

## Suggested fix

The patch maxgen applies, `vendor/patches/microhs-do-block.patch`:

1. Count the free occurrences of `i` directly, stopping at 2.
2. Take one more than the largest `a<n>` among the variables of the body and
   the substituted expression.

The patched compiler reaches a fixed point: compiled by itself or by stock
mhs, it writes the same `generated/mhs.c`. Result, `importing done` times:

| Binds | Stock | Patched |
|-|-|-|
| 100 | 725 ms | 317 ms |
| 200 | 4668 ms | 1121 ms |
| 600 | 112240 ms | 10785 ms |

The stock times here are from a later run than the table under
Measurements, on the same machine.

The rest is O(n^2): `dsCase` and `dsEqns` collect all variables of the
remaining block (`allVarsExpr`, `allVarsBind`) to pick fresh names, at each
nested case. A name supply threaded through desugaring would remove it.

## Impact

maxgen-lite users write a patch as one `do` block, one bind per box. A
500-box patch takes 219 s to compile; with the patch, 22.9 s.
