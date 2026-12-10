# Changelog

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Versions follow the [Haskell PVP](https://pvp.haskell.org/).

## [Unreleased]

### Added

- `maxgen-lite` (`lite/`, [guide](lite/README.md)): a second package that keeps each box's ports in a value. It needs only `base` and `RankNTypes`, so MicroHs compiles it; `mcabal install` installs it. MicroHs has no `DataKinds` or type families, so `build` reports bad cords, with maxgen's messages. Using a box from another patcher is still a compile error. It covers objects, subpatchers, variadic objects and signal expressions (`gen`, `msp`), but not the simulator or probes.

- Browser playground (`lite/web`, `make web`): MicroHs compiled to WebAssembly with maxgen-lite embedded. The page compiles and runs a patch in about 1 s, draws it, and saves or copies the `.maxpat`. A fresh compiler instance runs each build instead of driving the MicroHs REPL, so no state carries between builds.

- The signal compiler moved to `MaxGen.Lite.Expr`, in `maxgen-lite`, so both packages share it. It uses association lists instead of `Data.Map`, which MicroHs's `base` lacks.

- `cabal.project` lists both packages; `make test` and CI run `cabal test all`.

- MicroHs is vendored in `vendor/MicroHs` (commit in `vendor/MicroHs.ref`), without its tests, benchmarks, boards and web-mhs. `ghc-compat`, which `mcabal` needs for every package, is vendored in `vendor/ghc-compat` (version in `vendor/ghc-compat.version`), so `make web` needs no network. `scripts/vendor.sh` replaces both. `make test-mhs`, `demo-lite` and `web` build it on first use, so neither CI nor a contributor needs a separate checkout. A `microhs` CI job runs `make test-mhs demo-lite`.

- `SigS`, `Mono` and `Stereo` synonyms: `SigS l` is `Sig l 'Signal`, `Mono` and `Stereo` are signal port lists. Signal types and `gen @Mono` compile without `DataKinds`; `msp @"name"` still needs it for the name.

- `biquad` and `slide` signal filters, as `biquad~` and `slide~` in MSP and as `History` loops in gen. Their type has no `'Loop`, so a filter alone does not make an expression gen-only. Slide values below 1, including 0, act as 1, as measured in Max: the `slide~` reference does not say.

  `biquad` coefficients are numbers, not signals. Measured in Max, `biquad~` reads a signal coefficient once per vector. With `smooth 1`, the default, it ramps to the new value across the vector; with `smooth 0` it holds it. Neither matches gen, which would read it every sample.

- `test/data/probe.wav`: the first 1024 samples after the impulse of a Max recording, 50 channels. The probe tests read it when `build/out/probe.wav` is absent, so they run on a clean checkout. `make probe-fixture` refreshes it.

- `make gen` reads py2max's public `has_fixed_ports` and `get_object_info` instead of `_ARG_RESOLVERS`, `_VARIABLE_IO` and `_object_data`. It needs py2max 0.7.1 or later.

- `outletOrder` probe: a 3-output `msp` and gen codebox, one channel per output. It checks in Max that output k leaves outlet k. Every other probe has one output, so none could detect the port-order fix below.

- `outletX` probe: the same `msp` with its outlet boxes placed right to left, so x order and creation order disagree. `outletOrder` cannot tell the two rules apart, since its ports rise in x with creation order. Max agrees with `runMSP`: it numbers outlets by x.

- New probes go last. A recording that predates them lacks only trailing channels; those tests are pending, and the rest are still checked.

- CI (`.github/workflows/ci.yml`): build and test on GHC 9.6.7, without py2max or Max.

### Changed

- The probe patch writes its WAV 8192 samples after DSP starts, triggered by `edge~` from the stimulus, not 1.5 s after loadbang. With a slow audio device start, the timer wrote the buffer before it held the stimulus.

- Subpatcher and `msp` ports are numbered left to right in declaration order. Max numbers ports by x, and maxgen placed `inlet` and `outlet` boxes on the 4-column body grid. A port past a grid wrap landed left of the earlier ones, so Max swapped them. py2max layout keeps the x order it is given, so it kept the swap. Ports now sit in their own rows above and below the body. `runMSP` numbers ports by x, as Max does; numbering them by creation order hid the bug.

- A subpatcher inlet declared `'Bang`, `'MInt`, `'MFloat` or `'MList` rejects every other kind. It took any non-signal kind before, while the inner body was checked as if it received only the declared one. `'Signal` inlets still take numbers.

- Symbol atoms escape `,`, `;`, `"` and `\` with a backslash, and an empty symbol is written `""`. A comma in a symbol was read by Max as a separator. `$` is not escaped, so `$1` and `#0` arguments still work.

- `line~` and `curve~` outlet 1 is typed `Bang`, not `Signal`: it bangs when the ramp ends. py2max classified it as a signal. `make gen` and `Py.validate` need py2max 0.7.1 or later; earlier `validate` rejects `line~` outlet 1 into `counter`.

- `simulate`, `runGen` and `runMSP` index inputs in O(log n) and keep only the loop and delay history they can read. Input lookup walked the list each sample, so a run of n samples took O(n^2).

### Removed

- Constructors for `buddy`, `bondo`, `bucket`, `cycle`, `mtr`, `gate~`, `tapout~`, `fffb~`, `play~`, `sfrecord~` and `vst~`. Their port counts follow their arguments, but they were typed with fixed counts, so `buddy 3` had a 2-inlet type. Use `raw`.

### Fixed

- `clip` with `lo > hi` gives `hi`, as gen `clip` and `clip~` both do. The simulator and constant folding gave `lo`. Found by comparing 256 probe samples instead of 32: the ramp passes 4 at sample 32, where the probe's signal lower bound exceeds its upper bound.

- Constant folding no longer produces `Infinity` or `NaN` (e.g. `S.mtof 20000`). Neither backend can write them as a number; the operation is now emitted unfolded.

- `MAXGEN_PY2MAX` and the probe's WAV path may contain spaces. `MAXGEN_PY2MAX` is split on spaces outside single or double quotes.

- The gen expansion of `slide` selects one slide value, `y + d / max(switch(gt(d, 0), up, down), 1)`. It added a term per branch, `max(d, 0) / up + min(d, 0) / down`. A NaN in the slide value not taken then gave `0 / NaN`, so the output was NaN where `slide~` is finite. It made the random backend tests fail intermittently; seed 683266256 fails at test 1383 with `--qc-max-success=2000`. Gen `gt` and `switch` have not yet been recorded by the probe.

- `readWav` returns `Left` for a truncated `fmt ` chunk or zero channels instead of throwing.

## [0.1.0]

### Added

- Typed patch construction (`MaxGen.Typed`). A cord between incompatible ports is a compile error with a custom message, e.g. `Cannot connect metro outlet 0 (Bang) to cycle~ inlet 0: it rejects Bang`. `Patch s` carries a scope parameter, as `runST` does, so a box cannot leave the patcher that made it.

- 884 object constructors (`MaxGen.Objects`), generated from py2max's port model by `make gen`. The generated module is checked in, so building needs no Python. `test/data/oracle.json` checks every inlet and outlet against py2max.

- Variadic objects (`trigger`, `pack`, `unpack`, `route`, `select`, `gate`, `dac~`, `adc~`) whose port types follow their arguments. Subpatchers are functions from inlets to outlets.

- py2max bridge (`MaxGen.Py2Max`): layout, validation, SVG preview and `.amxd` output. It runs the py2max CLI on a written `.maxpat` instead of linking Python, so the interface is the file format.

- Signal expressions (`MaxGen.Signal`), compiled to a `gen.codebox~` (`gen`) or a `[p name]` of MSP objects (`msp`). Equal subexpressions share one node, and constants fold or become object arguments. `feedback` and `feedbackN` loops set a `'Loop` index that `msp` rejects at compile time. `delay` works in both backends.

- Offline simulator (`MaxGen.Sim`): a reference evaluator plus interpreters for the emitted gen code and MSP patcher. QuickCheck requires all three to agree on random expressions.

- Max probe (`make probe`, `MaxGen.Probe`): a patch that records 17 probes from Max into a WAV, which `make test` compares with the interpreters. It found that gen `phasor` runs one sample ahead of `phasor~`, and that gen `sqrt` of a negative is NaN where `sqrt~` gives 0. The gen backend now corrects both: a 1-sample `Delay` after `phasor`, and `sqrt(max(x, 0))`.

- Demo (`make demo`, `MaxGen.Demo`). Tests check that the README shows the demo's definitions and emitted gen code, and that every README Haskell block compiles with only the extensions it states.
