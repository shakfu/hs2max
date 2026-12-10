# MicroHs: a long `do` block compiles in near-cubic time, mostly in desugaring

Upstream: MicroHs (https://github.com/augustss/MicroHs). Draft, not filed.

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

The middle number is 0 because `typeCheck` and `desugar` are lazy. Their
work runs when `compileToCombinators` forces the module, so the abstraction
time includes them. Forcing each phase first in `compileModuleP` gives this
split. It forces typechecking with `length (showTModule showEDefs tmdl)` and
desugaring with `rnf dmdl`:

| Binds | Typecheck (includes printing) | Desugar | Abstraction |
|-|-|-|-|
| 100 | 1906 ms | 614 ms | 26 ms |
| 200 | 7642 ms | 4334 ms | 98 ms |

Desugaring grows 7x when n doubles. Abstraction stays small.

## Suspected cause

This is not confirmed by profiling. In the desugarer, each bind's lambda
seems to recompute variable sets over the rest of the block, or to
substitute into it. Candidates: `allVarsExpr` in `dsEqns`, and
`freeVars`/`substExp` in `eLet` (`src/MicroHs/Desugar.hs`). The comment on
`newVars` records an earlier fix for the same kind of quadratic in `dsBinds`.

## Impact

maxgen-lite users write a patch as one `do` block, one bind per box. A
500-box patch takes 219 s to compile. Split into functions of 50 binds, it
takes 5.2 s.
