# maxgen-lite examples

Each file is a whole program that writes `<Name>.maxpat` to the current directory. Run one with the [release binary](../../lite/README.md#install):

```text
maxgen-lite -r Pluck.hs
make examples-lite                          # all of them, into build/out/examples-lite
make examples-lite LITE=path/to/maxgen-lite # the same, with a release binary
```

`make examples-lite` uses `build/dist/maxgen-lite`, built by `make dist-lite` when its sources change.

| File | Shows |
|-|-|
| `Pluck.hs` | Karplus-Strong strings: `feedbackN` and `delay` in gen |
| `SampleHold.hs` | `switch` in a `feedback` loop: a sample-and-hold, gen only |
| `NoiseGate.hs` | `gt` and `switch` in MSP (`selector~ 2`), `slide` as an envelope follower |
| `Sequencer.hs` | control objects: `trigger`, `select`, `% 2`, `makenote` into `noteout` |
| `Additive.hs` | a harmonic bank from a Haskell list, one MSP voice per note from `mapM` |

`make test` compiles each with GHC; CI builds each with MicroHs.
