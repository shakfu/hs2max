# Changelog

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Versions follow the [Haskell PVP](https://pvp.haskell.org/).

## [Unreleased]

### Added

- `Hs2Max.Lite.Dsp` and `Hs2Max.Dsp`: envelopes, a band-limited saw, filters, pan and a reverb ([list](lite/README.md#dsp-helpers)). Both packages share one definition of each, through the classes `Dsp` and `DspLoop`. `decay` and `onePole` use `slide` instead of `feedback`, so `msp` accepts them. Times and frequencies can be signals and hold at any sample rate, except in the `biquad` filters, which assume 48 kHz.

- `feedbacks` closes loops that read each other. Nested `feedback` could express them, but each state computed the others again: five states took 2850 operators, and take 50 with `feedbacks`.

- Signals have a `Floating` instance, `floor` and `samplerate`. `make probe` has 21 new channels for these and `feedbacks`, recorded in Max 9. By Max's reference, `log~` gives 1e-8 for an input of 0 or less and gen gives NaN, so the input is kept at 1e-30 or more in both.

- `make build-aihc` builds `hs2max-demo` and `hs2max-probe` with [aihc](https://github.com/ai-haskell-compiler/aihc) at `-O2`, into `build/aihc`. The patches they write are byte-identical to the GHC build's. The `hs2max-demo` binary is 1.9 MB.

- `make test-aihc` runs `spec` and `lite-spec` built by aihc, and checks that aihc rejects each `test/fail` case and accepts it with the fault corrected. It builds in `build/aihc-test`, because `aihc test` adds the test dependencies to `aihc.lock`.

- A playground example with a harpsichord: the whole of Mozart's Rondo alla Turca (K. 331), with its repeats, from the public domain edition of the [Mutopia Project](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=108). Each key has a modelled string with a quill and a damper. The keys light up as they play, and a click plays one.

- A playground example in the style of the electronic music of the 1970s: two sequencers that weave, strings through a phaser, wind, a gliding lead and an echo. A light flashes for each note of each instrument, and a bar shows how far the piece has come. The piece is original.

- A playground example for an ensemble of Japanese drums. The drums are physical models: a mallet sets the modes of a round skin ringing. The score is text, with a line per drum, and sliders set the speed, the size of the drums, the force of the strokes and the hall. The piece is original.

- A playground example with a church organ: the opening of Bach's Toccata and Fugue in D minor (BWV 565), the start of its fugue and its last chords. Six toggles pull the stops, and sliders set the size of the church and the speed.

- A playground example in the style of 1980s TV chase music: the filter of the acid bass example, with sliders for its cutoff and resonance, gated drums, tom fills, and a lead synthesizer with bends and vibrato. The tune is original.

### Changed

- Arrange in the playground puts a box under the one that feeds it, when that does not make the drawing wider.

- The playground draws the background colour (`bgcolor`) of toggles, and Arrange puts narrow boxes close together.

### Fixed

- An infinite or NaN constant in a signal is an error. It was written to gen code as `Infinity`: `realToFrac` turns NaN into a large number, which hid it.

## [0.2.0]

### Added

- `hs2max-lite` (`lite/`, [guide](lite/README.md)): a second package that keeps each box's ports in a value. It needs only `base` and `RankNTypes`, so MicroHs compiles it; `mcabal install` installs it. MicroHs has no `DataKinds` or type families, so `build` reports bad cords, with hs2max's messages. Using a box from another patcher is still a compile error. It covers objects, subpatchers, variadic objects and signal expressions (`gen`, `msp`), but not the simulator or probes.

- Browser playground (`lite/web`, `make web`): MicroHs compiled to WebAssembly with hs2max-lite embedded. The page compiles and runs a patch in about 1 s, draws it, and saves or copies the `.maxpat`. A fresh compiler instance runs each build instead of driving the MicroHs REPL, so no state carries between builds.

- The playground plays the built patch (`lite/web/player.js`), in an AudioWorklet. It covers the objects that `gen` and `msp` emit, gen codeboxes, and about 100 common control and MSP objects ([list](lite/README.md#playing-a-patch)); the page names any it lacks. Boxes such as toggles and number boxes work in the drawing. `make test-player` compares it with every channel of `test/data/probe-vectors.json`, and `make test-web` plays each example. Play switches on a toggle that drives a `metro`, which Max leaves to a click. Two plucked-string examples were added; one plays the first 19 bars of Bach's Prelude in C (BWV 846).

- The playground names the objects and gen operators a playing patch uses that have no Max recording. `make test-player` keeps that list equal to `probe-vectors.json`, and now replays `!-~` and `!/~` as recorded instead of as `-~` and `/~`.

- The Bach example sends its notes from a `message` box. In Max, `loadmess` sends at most 256 items, so bars 17 to 19 lost their notes. The player now has the same limit, and says so.

- The playground links to the project on GitHub.

- A playground example with the instruments of 1980s synth-pop: a sequenced bass, a drum machine, a pad and a lead with echo, entering one by one. The tune is original.

- A playground example with a heavy sequenced synth bass, over a kick, hi-hat, snare, choir pad and sequencer line. Its patterns are text, one character per sixteenth. The tune is original.

- A playground example that plays the chorus of Irving Berlin's "Puttin' on the Ritz" (1929) on synthesizers, with sliders for tempo, swing, key, brightness and year. The year slider goes back to a 1929 gramophone. The song is in the public domain in the US, but not in every country.

- Six playground examples: a drum machine with patterns as text, an acid bass, FM bells with a stereo echo, two players that drift apart, a Shepard tone, and an instrument played with sliders.

- `make player-probe` writes a patch that Max records and the player also runs; `make test-player` compares the two in 177 channels ([details](docs/dev/player-probe.md)). It found these errors in the player, now fixed: `pow~` had its operands swapped; `saw~`, `rect~` and `tri~` were 6 dB too loud and started at the wrong phase; gen `?:` ran only the chosen branch, which froze a `phasor` in the other; `scale` with an exponent used the curve of `@classic 0`; an int division by 0 gave 0, where Max divides by 1.

- `make test-page` loads the playground in headless Chrome, plays a patch and uses its boxes. `make test-web` runs it, so a page whose script fails is not deployed; the Node checks never run that script.

- The signal compiler moved to `Hs2Max.Lite.Expr`, in `hs2max-lite`, so both packages share it. It uses its own hash-keyed tree instead of `Data.Map`, which MicroHs's `base` lacks.

- `cabal.project` lists both packages; `make test` and CI run `cabal test all`.

- MicroHs is vendored in `vendor/MicroHs` (commit in `vendor/MicroHs.ref`), without its tests, benchmarks, boards and web-mhs. `ghc-compat`, which `mcabal` needs for every package, is vendored in `vendor/ghc-compat` (version in `vendor/ghc-compat.version`), so `make web` needs no network. `scripts/vendor.sh` replaces both. `make test-mhs`, `demo-lite` and `web` build it on first use, so neither CI nor a contributor needs a separate checkout. A `microhs` CI job runs `make test-mhs demo-lite`.

- `SigS`, `Mono` and `Stereo` synonyms: `SigS l` is `Sig l 'Signal`, `Mono` and `Stereo` are signal port lists. Signal types and `gen @Mono` compile without `DataKinds`; `msp @"name"` still needs it for the name.

- `biquad` and `slide` signal filters, as `biquad~` and `slide~` in MSP and as `History` loops in gen. Their type has no `'Loop`, so a filter alone does not make an expression gen-only. Slide values below 1, including 0, act as 1, as measured in Max: the `slide~` reference does not say.

  `biquad` coefficients are numbers, not signals. Measured in Max, `biquad~` reads a signal coefficient once per vector. With `smooth 1`, the default, it ramps to the new value across the vector; with `smooth 0` it holds it. Neither matches gen, which would read it every sample.

- `examples/lite`: five hs2max-lite programs: Karplus-Strong strings, a sample-and-hold, a noise gate in MSP, a MIDI drum sequencer, and an additive organ built from a list. `make test` compiles each with GHC. `make examples-lite` builds each with the `hs2max-lite` binary, or the one named by `LITE=`; CI runs it with each release binary.

- `make hs2max-lite` builds `build/dist/hs2max-lite`: the MicroHs compiler with hs2max-lite embedded, 1.9 MiB. `hs2max-lite Patch.hs` runs the patch with no C compiler. The binary always passes `-r`; without it, MicroHs writes `out.comb`, exits 0 and writes no `.maxpat`. It sets a 10M-cell heap instead of MicroHs's 50M (peak RSS 181 MiB instead of 796 MiB; measurements in `docs/dev/native-lite-heap.md`). `lite/dist/LiteMain.hs` passes `-q`, since an embedded binary otherwise warns about a missing `mhs.conf` on stdout on every run. `make check-lite` reports its size and timings, and fails if a patch prints anything, or if a type error does not print and exit 1. CI builds a static `linux-x86_64` and `linux-arm64` binary and a universal macOS one on every push; a version tag such as `0.2.0` publishes them as release archives with `SHA256SUMS`. A universal macOS binary avoids an Intel runner. The macOS binary is not signed.

- `hs2max-lite --help` prints its own usage; `--mhs-help` prints MicroHs's options, which it still accepts. A bare `-i` means `--interactive`. MicroHs's bare `-i` clears the module search path, which would stop the REPL finding the file; it is now `--clear-search-path`. With no file, or with `-i FILE.hs` (`--interactive`), it starts the MicroHs REPL with `Hs2Max.Lite`, `Hs2Max.Lite.Objects as O`, `Hs2Max.Lite.Signal as S` and the file imported. MicroHs writes `import M` for each module argument, so passing `qualified Hs2Max.Lite.Objects as O` as one adds the alias without patching MicroHs. The examples are now `module Pluck where`: the REPL rejects a file whose module name is not its file name, and `hs2max-lite Pluck.hs` runs `main` of any module.

- `writePatch path p` writes the patch, or prints `build`'s errors to stderr and exits 1. It replaces the `either ... exitFailure` line in each example.

- Comparisons `gt`, `lt`, `eq` (1 or 0) and `switch c a b` (`a` where `c` is not 0, else `b`), in both packages. gen writes `gt`, `lt`, `eq` and `switch`. MSP writes `>~`, `<~` and `==~`, flipping `>~` and `<~` when the constant is on the left. It runs `switch` as `selector~ 2` with control `2 - (c != 0)`; the `!=~ 0` is dropped when `c` is a comparison. MSP has no conditional operator, and arithmetic selection (`b + c * (a - b)`) would let a NaN or infinity in the branch not taken reach the output. The signal function is `switch`, not `select`, because `select` is already the Max object. Six probes check them in Max.

- `test/data/probe-vectors.json` (`make probe-vectors`, [format](docs/dev/probe-vectors.md)): the probe recording as test data for other implementations. Each channel has the graph Max ran, its gen~ code, the stimulus and the recorded samples. A shared file over porting the compiler to py2max: gen-dsp's graph frontend already covers more operators, and what hs2max adds is the measurements. `make test` fails when the file is stale.

- `test/data/probe.wav`: the first 1024 samples after the impulse of a Max recording, 68 channels. The probe tests read it when `build/out/probe.wav` is absent, so they run on a clean checkout. `make probe-fixture` refreshes it.

- `make gen` reads py2max's public `has_fixed_ports` and `get_object_info` instead of `_ARG_RESOLVERS`, `_VARIABLE_IO` and `_object_data`. It needs py2max 0.7.1 or later.

- `outletOrder` probe: a 3-output `msp` and gen codebox, one channel per output. It checks in Max that output k leaves outlet k. Every other probe has one output, so none could detect the port-order fix below.

- `outletX` probe: the same `msp` with its outlet boxes placed right to left, so x order and creation order disagree. `outletOrder` cannot tell the two rules apart, since its ports rise in x with creation order. Max agrees with `runMSP`: it numbers outlets by x.

- `phasorNegative`, `phasorSr` and `phasorAboveSr` probes: `phasor` at -sr/4, sr and 1.5 sr, outside the range the `phasor` probe covers. They record what gen-dsp's phasor should match.

- New probes go last. A recording that predates them lacks only trailing channels; those tests are pending, and the rest are still checked.

- CI (`.github/workflows/ci.yml`): build and test on GHC 9.6.7, without py2max or Max.

### Changed

- Renamed maxgen to hs2max, after py2max, which it builds on and writes the same JSON as. "gen" also read as Max's Gen. The packages are `hs2max` and `hs2max-lite`, the modules `Hs2Max.*` and `Hs2Max.Lite.*`, the binary `hs2max-lite`, and the py2max variable `HS2MAX_PY2MAX`. Released sections below keep the old names.

- The probe patch writes its WAV 8192 samples after DSP starts, triggered by `edge~` from the stimulus, not 1.5 s after loadbang. With a slow audio device start, the timer wrote the buffer before it held the stimulus.

- Subpatcher and `msp` ports are numbered left to right in declaration order. Max numbers ports by x, and hs2max placed `inlet` and `outlet` boxes on the 4-column body grid. A port past a grid wrap landed left of the earlier ones, so Max swapped them. py2max layout keeps the x order it is given, so it kept the swap. Ports now sit in their own rows above and below the body. `runMSP` numbers ports by x, as Max does; numbering them by creation order hid the bug.

- A subpatcher inlet declared `'Bang`, `'MInt`, `'MFloat` or `'MList` rejects every other kind. It took any non-signal kind before, while the inner body was checked as if it received only the declared one. `'Signal` inlets still take numbers.

- Symbol atoms escape `,`, `;`, `"` and `\` with a backslash, and an empty symbol is written `""`. A comma in a symbol was read by Max as a separator. `$` is not escaped, so `$1` and `#0` arguments still work.

- `line~` and `curve~` outlet 1 is typed `Bang`, not `Signal`: it bangs when the ramp ends. py2max classified it as a signal. `make gen` and `Py.validate` need py2max 0.7.1 or later; earlier `validate` rejects `line~` outlet 1 into `counter`.

- The vendored MicroHs carries `vendor/patches/microhs-do-block.patch`, and `scripts/vendor.sh` applies it and regenerates `generated/mhs.c`. A `do` block of n binds compiled in O(n^3), in desugaring: `eLet` counted uses with a `freeVars` that is quadratic in lambda depth, and `substExp` searched for a fresh name from `a0` on each rename. A 500-box hs2max-lite block compiles in 22.9 s instead of 219 s; it is still O(n^2), so blocks of about 100 boxes stay the advice ([docs/dev/native-lite-heap.md](docs/dev/native-lite-heap.md)). A patch over waiting for upstream, because every hs2max-lite patch is a `do` block. `make` rebuilds `mhs` when `generated/mhs.c` changes.

- `x + 0`, `x - 0`, `x * 1` and `x / 1` fold to `x`; each was a box. Where `x` is `-0`, `x + 0` was `+0`. `x * 0` is kept: it is NaN where `x` is infinite or NaN.

- `simulate`, `runGen` and `runMSP` index inputs in O(log n) and keep only the loop and delay history they can read. Input lookup walked the list each sample, so a run of n samples took O(n^2).

### Removed

- Constructors for `buddy`, `bondo`, `bucket`, `cycle`, `mtr`, `gate~`, `tapout~`, `fffb~`, `play~`, `sfrecord~` and `vst~`. Their port counts follow their arguments, but they were typed with fixed counts, so `buddy 3` had a 2-inlet type. Use `raw`.

### Fixed

- `runMSP` modelled `phasor~` as wrapping its phase into (0, 1]. Max subtracts 1 at most once per sample, so above the sample rate the phase grows: at 1.5 sr it reaches 127.5 after 256 samples. Found by the `phasorAboveSr` probe.

- `clip` with `lo > hi` gives `hi`, as gen `clip` and `clip~` both do. The simulator and constant folding gave `lo`. Found by comparing 256 probe samples instead of 32: the ramp passes 4 at sample 32, where the probe's signal lower bound exceeds its upper bound.

- Constant folding no longer produces `Infinity` or `NaN` (e.g. `S.mtof 20000`). Neither backend can write them as a number; the operation is now emitted unfolded.

- `HS2MAX_PY2MAX` and the probe's WAV path may contain spaces. `HS2MAX_PY2MAX` is split on spaces outside single or double quotes.

- The gen expansion of `slide` selects one slide value, `y + d / max(switch(gt(d, 0), up, down), 1)`. It added a term per branch, `max(d, 0) / up + min(d, 0) / down`. A NaN in the slide value not taken then gave `0 / NaN`, so the output was NaN where `slide~` is finite. It made the random backend tests fail intermittently; seed 683266256 fails at test 1383 with `--qc-max-success=2000`.

- `readWav` returns `Left` for a truncated `fmt` chunk or zero channels instead of throwing.

- A signal value reused in an expression is compiled once. `compile`, `lowerGen`, `recTerm` and `hasLoop` walked the expanded tree, so 64 levels of `v + v` took 2^64 steps, and `lowerGen` copied each use. Each `App` and `Rec` now carries a 64-bit structural hash, built from its children's in O(1), and passes memoize by it. Graph nodes are still merged by exact comparison. A hash collision between two different subterms would merge them; for n subterms the chance is about n^2 / 2^65. Observable sharing (`StableName`) was the alternative, but MicroHs has none. `Term` is now abstract except `Const` and `Input`; `lowerGen` takes all outputs, so they share one lowered graph. In hs2max-lite, an error in a reused value is reported once instead of once per use.

  Graph building, gen code and MSP wiring look nodes up in hash-keyed trees instead of association lists. Cord `order` is counted by one sort instead of a scan per cord, in both packages. Each was O(n^2). In `cabal repl`, 2000 and 4000 terms build in 0.74 s and 1.55 s with `gen`, and in 2.4 s and 4.5 s with `msp`, which took 22 s and 95 s. The output is unchanged.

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
