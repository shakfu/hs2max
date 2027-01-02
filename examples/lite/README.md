# hs2max-lite examples

Each file is a whole program that writes `<Name>.maxpat` to the current directory. Run one with the [release binary](../../lite/README.md#install):

```text
hs2max-lite Pluck.hs
hs2max-lite -i Pluck.hs                     # REPL with Pluck's definitions; see lite/README.md#repl
make examples-lite                          # all of them, into build/out/examples-lite
make examples-lite LITE=path/to/hs2max-lite # the same, with a release binary
```

`make examples-lite` uses `build/dist/hs2max-lite`, built by `make hs2max-lite` when its sources change.

| File | Shows |
|-|-|
| `Pluck.hs` | Karplus-Strong strings: `feedbackN` and `delay` in gen |
| `SampleHold.hs` | `switch` in a `feedback` loop: a sample-and-hold, gen only |
| `NoiseGate.hs` | `gt` and `switch` in MSP (`selector~ 2`), `slide` as an envelope follower |
| `Sequencer.hs` | control objects: `trigger`, `select`, `% 2`, `makenote` into `noteout` |
| `Additive.hs` | a harmonic bank from a Haskell list, one MSP voice per note from `mapM` |
| `Subtractive.hs` | `Hs2Max.Lite.Dsp`: saws, filters, envelopes and a pan |

`make test` compiles each with GHC; CI builds each with MicroHs.
