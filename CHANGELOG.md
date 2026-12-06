# Changelog

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Versions follow the [Haskell PVP](https://pvp.haskell.org/).

## [Unreleased]

### Added

- `SigS`, `Mono` and `Stereo` synonyms: `SigS l` is `Sig l 'Signal`, `Mono` and `Stereo` are signal port lists. Signal types and `gen @Mono` compile without `DataKinds`; `msp @"name"` still needs it for the name.

- `biquad` and `slide` signal filters, as `biquad~` and `slide~` in MSP and as `History` loops in gen. Their type has no `'Loop`, so a filter alone does not make an expression gen-only. Slide values below 1, including 0, act as 1, as measured in Max: the `slide~` reference does not say.

  `biquad` coefficients are numbers, not signals. Measured in Max, `biquad~` reads a signal coefficient once per vector. With `smooth 1`, the default, it ramps to the new value across the vector; with `smooth 0` it holds it. Neither matches gen, which would read it every sample.

### Changed

- The probe patch writes its WAV 8192 samples after DSP starts, triggered by `edge~` from the stimulus, not 1.5 s after loadbang. With a slow audio device start, the timer wrote the buffer before it held the stimulus.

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
