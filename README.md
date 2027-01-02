# hs2max

hs2max generates Max/MSP patches in Haskell, with typed ports. A patch is a program: each box is a value, `~>` draws a patchline, and signal expressions compile to a gen~ codebox or an MSP subpatcher. Broken patchlines are reported before Max opens the patch.

The [online playground](https://shakfu.github.io/hs2max/) edits, builds, draws and plays Max patches in the browser. It runs hs2max-lite, which is possible because MicroHs compiles to WebAssembly.

There are two implementations. They share the 873 objects and the signal compiler, and write the same JSON for the same patch.

| | hs2max-lite | hs2max |
|-|-|-|
| Platform | [MicroHs](https://github.com/augustss/MicroHs) | [Haskell](https://www.haskell.org) |
| Needs | a release binary or a browser | GHC and cabal |
| A bad patchline | listed when `build` runs | a compile error at its line |
| Types | `Node s`, `Sig` | ports in the type: `Node s "metro" '[ '[ ], '[ ]] '[ 'Bang]` |
| py2max | layout | layout, validate, preview, `.amxd` |
| Simulator | no | yes |
| Guide | [lite/README.md](lite/README.md) | this file |

Start with hs2max-lite. Its errors have the same text as hs2max's. It comes in two forms:

- `hs2max-lite`, a single executable: the MicroHs compiler, its `base` library and the hs2max-lite library. `hs2max-lite Synth.hs` compiles `Synth.hs` and runs it, and the program writes the `.maxpat`. With no file, it starts a [REPL](lite/README.md#repl) with hs2max-lite imported. It needs no C compiler, Haskell toolchain or other files. Download a [release](lite/README.md#install), or build it with `make hs2max-lite`.
- The [browser playground](https://shakfu.github.io/hs2max/): the same compiler as WebAssembly.

![browser-playground](docs/media/hs2max-screenshot.png)

Use hs2max if you already work with GHC, or need what it adds: errors at compile time, the signal simulator, and py2max validation, preview and Max for Live devices.

[hs2max and hs2max-lite compared](#hs2max-and-hs2max-lite-compared) shows the same patch in each.

## hs2max-lite

```haskell
{-# LANGUAGE OverloadedStrings #-}

import Hs2Max.Lite
import qualified Hs2Max.Lite.Objects as O
import qualified Hs2Max.Lite.Signal as S

synth :: Patch s ()
synth = do
  pitch <- O.toggle [] >- O.metro [250] >- O.random [12] >- O.plus [60] >- O.mtof []
  voice <- gen 1 (\[f] -> [S.tanh ((S.cycle f + S.cycle (f * 1.005)) * 0.4)])
  speakers <- O.ezdac_ []
  pitch ~> voice
  voice ~> speakers
  voice ~> inl 1 speakers

main :: IO ()
main = writePatch "synth.maxpat" synth
```

```text
hs2max-lite Synth.hs    # writes synth.maxpat
```

[lite/README.md](lite/README.md) covers install, boxes, subpatchers and signal expressions. [examples/lite](examples/lite/README.md) has five more programs.

## hs2max

Typed patch generation on top of [py2max](https://github.com/shakfu/py2max). A patchline between incompatible ports is a compile error. py2max lays out, validates, renders and packages the result.

```haskell
{-# LANGUAGE DataKinds, MonoLocalBinds, OverloadedStrings #-}

import Hs2Max
import Hs2Max.Objects qualified as O
import Hs2Max.Py2Max qualified as Py

synth :: Patch s ()
synth = do
  on    <- O.toggle []
  tick  <- O.metro [250]
  notes <- O.random [12]
  pitch <- O.mtof []
  osc   <- O.cycle_ []
  out'  <- O.ezdac_ []
  on ~> tick
  tick ~> notes
  notes ~> pitch
  pitch ~> osc
  osc ~> out'
  osc ~> inl @1 out'

main :: IO ()
main = do
  py <- Py.py2maxFromEnv
  Py.save py (Just "flow") "build/out/synth.maxpat" (build synth)
```

hs2max code needs three extensions:

- `DataKinds`, for port types such as `'Signal` and `inl @1`. The synonyms `SigS`, `Mono` and `Stereo` avoid it in signal types and `gen` calls.

- `MonoLocalBinds`, so GHC does not warn on matching inputs like `\(f :& HNil)`.

- `OverloadedStrings`, for `Text` arguments such as `raw "myext 1 2"`.

### What the types check

| Mistake | Error |
|-|-|
| `metro ~> cycle~` | `Cannot connect metro outlet 0 (Bang) to cycle~ inlet 0: it rejects Bang` |
| `out @1 metro` | `metro has no outlet 1 (it has 1)` |
| `inl @2 (dac~ 1 2)` | `dac~ has no inlet 2 (it has 2)` |
| `ezdac~ ~> print` | `ezdac~ has no outlet 0 (it has 0)` |
| `out @1 (trigger i b) ~> cycle~` | `Cannot connect trigger outlet 1 (Bang) to cycle~ inlet 0: it rejects Bang` |
| an outer box used inside a subpatcher | `Couldn't match type 't' with 's'` |
| `toggle [1]` (arguments to a UI box) | `No instance for Num Pair` |

- **Objects:** each of the 873 constructors in `Hs2Max.Objects` has a type that lists its inlet rejections and outlet kinds.

- **Variadic objects:** `trigger`, `pack`, `unpack`, `route`, `select`, `gate`, `dac~` and `adc~` take their port types from their arguments.

- **Subpatchers:** a subpatcher is a function from its inlets to its outlets. Its inner patcher has its own scope, as `runST` does:

  ```haskell
  fx <- subpatcher @"fx" @'[ 'Signal] $ \(i :& HNil) -> do
    g <- O.times_ [0.5]
    i ~> g
    pure (Export g :& HNil)
  ```

- **Escape hatch:** `raw @2 @1 "myext 1 2"` gives an unchecked box.

- **Runtime errors:** a patchline cannot fail at runtime. These still call `error` during `build`: `raw ""`, `feedbackN` or `feedbacks` below 1, a negative `delay`, `signum` or an inverse function such as `asin` on a signal, arithmetic on `Atom`, an infinite or NaN constant in a signal, and `unsafeInput` past the declared inputs of `msp`.

### Signal expressions

Sound is written as pure expressions and compiled to gen~ or MSP. Control stays in `Patch`, where `>-` chains outlet 0 into inlet 0.

The demo (`Hs2Max.Demo`, run by `app/Main.hs`) plays random notes through two voices. The left voice is gen~ with a lowpass loop; the right is MSP an octave down. `make demo` writes `build/out/synth.maxpat` and `build/out/synth.svg`.

```haskell
{-# LANGUAGE DataKinds, MonoLocalBinds, OverloadedStrings #-}

import Hs2Max
import Hs2Max.Objects qualified as O
import Hs2Max.Py2Max qualified as Py
import Hs2Max.Signal qualified as S

-- Two detuned oscillators, soft-clipped. Usable in either backend.
voice :: SigS l -> SigS l
voice f = S.tanh ((S.cycle f + S.cycle (f * 1.005)) * 0.4)

-- One-pole lowpass: a one-sample loop, so gen~ only.
smooth :: SigS 'Loop -> SigS 'Loop
smooth x = feedback (\y -> x * 0.1 + y * 0.9)

synth :: Patch s ()
synth = do
  pitch <- O.toggle [] >- O.metro [250] >- O.random [12] >- O.plus [60] >- O.mtof []
  left <- gen @Mono $ \(f :& HNil) -> smooth (voice f) :& HNil
  right <- msp @"voice" @Mono $ \(f :& HNil) -> voice (f * 0.5) :& HNil
  speakers <- O.ezdac_ []
  pitch ~> left
  pitch ~> right
  left ~> speakers
  right ~> inl @1 speakers

main :: IO ()
main = do
  py <- Py.py2maxFromEnv
  Py.save py (Just "flow") "build/out/synth.maxpat" (build synth)
  Py.validate py "build/out/synth.maxpat" >>= either fail putStr
  Py.preview py "build/out/synth.maxpat" "build/out/synth.svg"
```

The patch has 8 boxes: `toggle`, `metro 250`, `random 12`, `+ 60`, `mtof`, a `gen.codebox~`, `[p voice]` and `ezdac~`. The codebox holds:

```text
History h1;
v1 = cycle(in1);
v3 = in1 * 1.005;
v4 = cycle(v3);
v5 = v1 + v4;
v7 = v5 * 0.4;
v8 = tanh(v7);
v10 = v8 * 0.1;
v13 = h1 * 0.9;
v14 = v10 + v13;
h1 = v14;
out1 = v14;
```

- `gen` writes one `gen.codebox~`. `msp` writes a `[p name]` of MSP objects. Both return typed boxes.

- Equal subexpressions compile to one node. `noise` takes a label: `noise "a"` twice is one generator, `noise "a"` and `noise "b"` are two.

- Constants fold (`mtof 69 * 2` is `880`) and become object arguments (`*~ 0.4`, `!-~ 1`, `clip~ -1 1`).

- `feedback` is a one-sample loop, compiled to a gen `History`. `feedbackN d` loops through a `d`-sample gen `Delay`, e.g. a comb filter or Karplus-Strong. `feedbacks` closes loops that read each other, for filters with more than one state. All set the `'Loop` index. `msp` accepts only `'NoLoop`, so a loop in MSP fails with `Expected: Sig NoLoop Signal`.

- `delay d x` delays without a loop, so both backends take it (`delay~` in MSP).

- Operators: `+ - * /`, `abs`, `min`, `max`, `cycle`, `phasor`, `noise`, `tanh`, `clip`, `mtof`, `sqrt`, `delay`. Each means the same in both backends, checked in Max by `make probe` (see Simulator).

- Prelude's `exp`, `log`, `sin`, `cos`, `tan`, `sinh`, `cosh`, `pi` and `**` work on signals, with `S.floor` and `S.samplerate`. Their MSP forms (`sinx~`, `cosx~`, `tanx~`, `log~`, `pow~`, `trunc~`, `mstosamps~`) are checked in Max by `make probe` too.

- Comparisons `gt`, `lt` and `eq` give 1 or 0. `switch c a b` is `a` where `c` is not 0, else `b`: gen `switch`, MSP `selector~ 2`.

- Filters: `biquad a0 a1 a2 b1 b2 x` (`biquad~`) and `slide up down x` (`slide~`). They need no `feedback`, so both backends take them; gen expands each into a `History` loop. `biquad` coefficients are numbers: `biquad~` reads a signal coefficient once per vector, with `smooth` on or off. Slide values are time constants in samples.

  ```haskell
  -- One-pole lowpass. b1 is subtracted, so a pole at 0.9 is b1 = -0.9.
  onePole :: SigS l -> SigS l
  onePole = S.biquad 0.1 0 0 (-0.9) 0

  -- DC blocker: y = x - x[-1] + 0.9997 y[-1].
  dcBlock :: SigS l -> SigS l
  dcBlock = S.biquad 1 (-1) 0 (-0.9997) 0

  -- Lowpass from the Audio EQ Cookbook, at a sample rate fixed at build time.
  lowpass :: Double -> Double -> Double -> SigS l -> SigS l
  lowpass sr hz q = S.biquad (b0 / a0) (b1 / a0) (b0 / a0) (a1 / a0) (a2 / a0)
    where
      w = 2 * pi * hz / sr
      alpha = sin w / (2 * q)
      b0 = (1 - cos w) / 2
      b1 = 1 - cos w
      a0 = 1 + alpha
      a1 = -2 * cos w
      a2 = 1 - alpha

  -- Envelope follower: rises with a 10-sample time constant, falls with 4800.
  follower :: SigS l -> SigS l
  follower x = S.slide 10 4800 (abs x)

  -- Portamento: a pitch glides to each new value over about 2400 samples.
  glide :: SigS l -> SigS l
  glide = S.slide 2400 2400
  ```

- `Hs2Max.Dsp` has envelopes, filters, a saw and a reverb built from these operators: `D.decay`, `D.adsr`, `D.saw`, `D.svf`, `D.fdn` and more ([list](lite/README.md#dsp-helpers)).

- A value reused in an expression is compiled once, however deep: 64 levels of `v + v` compile to 64 additions.

### Simulator

`Hs2Max.Sim` renders expressions offline:

```haskell
-- [0.1, 0.09, 0.081, ...]
lowpassResponse :: [Double]
lowpassResponse = head (simulate 48 [impulse] [feedback (\y -> x * 0.1 + y * 0.9)])
  where
    x = S.unsafeInput 1
    impulse = 1 : replicate 47 0
```

It has three interpreters:

- `evalGraph` runs the compiled graph.

- `runGen` parses and runs the gen code hs2max emits.

- `runMSP` runs the boxes and patchlines of an emitted MSP subpatcher, using MSP's argument and inlet rules.

The tests check closed forms against `evalGraph`: impulse responses of a one-pole lowpass and a comb filter, a delay, and phasor and cycle values. QuickCheck then requires all three interpreters to agree on random expressions, including loops for gen. Injecting `-~` in place of `!-~` makes three tests fail.

The interpreters share arithmetic and oscillator code. `runGen` and `runMSP` add what `make probe` measured in Max 9, which differs between the backends:

| | gen | MSP | hs2max |
|-|-|-|-|
| `phasor` | advances, then outputs | outputs, then advances | emits gen `phasor` through a 1-sample `Delay` |
| `sqrt` of a negative | NaN | 0 | emits gen `sqrt(max(x, 0))` |
| `phasor` at exactly phase 1 | 0 | 1 | not corrected |

Because of the last row, the random tests compare MSP with `simulateMSP`, which uses `phasor~`'s wrap rule. Gen is compared with `simulate`. A frequency that changes sign can land the phase on exactly 1.

The probe confirmed in both backends: `cycle` is a cosine from phase 0; `clip(x, lo, hi)` order, and `hi` when `lo > hi`; division by zero gives 0; negative literals; `mtof` at 440 Hz; noise in [-1, 1]. It also confirmed gen `History`, `Delay d(n)`, `d.write`/`d.read(n)` in and out of loops, and `delay~ n n`. For filters: `biquad~`'s equation and coefficient order with constant coefficients, and `slide~` with constant or signal slide values, below 1 acting as 1. For signal math: `exp`, `log` above 0, `sin`, `cos`, `tan`, `**`, `floor`, `samplerate`, and the objects `msp` uses for them. For `gen`: the coupled loops of `feedbacks`. For `msp`: output k leaves outlet k, and Max numbers outlets by x, not creation order.

To rerun the probe, run `make probe` and open `build/out/probe.maxpat` in Max. The patch turns DSP on, records 89 channels into a `buffer~`, and writes `build/out/probe.wav`. `make test` then compares each channel with `runGen` or `runMSP` on the code that backend emits. Each test names what it checks, e.g. `clip/gen: clip(x, lo, hi) argument order`. A codebox that fails to compile in Max records zeros. Probes are listed in `Hs2Max.Probe`. A recording from an older probe patch fails where the emitted code has changed since. New probes go last; their channels are pending in an older recording. Without `build/out/probe.wav`, the tests read `test/data/probe.wav`, the first 1024 samples after the impulse. `make probe-fixture` refreshes it from a new recording; run `make probe-vectors` after it, or `make test` fails on stale vectors.

### Where the types stop

- Generated objects reject exactly what py2max's `message_error` rejects; `test/data/oracle.json` checks every inlet for signal, bang, int and float. Where py2max is unsure, the inlet rejects nothing.

- Variadic objects and subpatchers are stricter than py2max. Their outlet kinds come from arguments or declarations, which py2max does not read.

- Not checked: attribute names and values, and the order of control fan-out from one outlet. `py2max validate` covers attributes.

- Objects whose ports follow content (`js`, `poly~`, `mc.*`) or unmodelled arguments (`expr`, `matrix~`, `buddy`, `bondo`, `bucket`, `cycle`, `mtr`, `gate~`, `tapout~`, `fffb~`, `play~`, `sfrecord~`, `vst~`) have no constructor. Use `raw`.

### How it uses py2max

- **At generation:** `make gen` runs `scripts/gen_objects.py` inside py2max. It writes `src/Hs2Max/Objects.hs` and `test/data/oracle.json`. The generated module lives in the repo, so building needs no Python.

- **At runtime:** `Hs2Max.Py2Max` writes a `.maxpat` and runs `py2max optimize`, `validate` and `preview`. A `.amxd` destination produces a Max for Live device.

Both need py2max 0.7.1 or later. `make gen` reads its `has_fixed_ports`. Before 0.7.1, `validate` typed `line~` and `curve~` outlet 1 as a signal, so it rejected a valid patchline such as `line~` into `counter`.

`HS2MAX_PY2MAX` sets the py2max command, e.g. `uv run --project ../py2max py2max`.

## hs2max and hs2max-lite compared

hs2max-lite is plain Haskell. [MicroHs](https://github.com/augustss/MicroHs) compiles it, so it needs no GHC. Ports are values, not types: `build` checks patchlines when it runs, and returns every error.

| | hs2max | hs2max-lite |
|-|-|-|
| Compilers | GHC, [aihc](https://github.com/ai-haskell-compiler/aihc) | MicroHs, GHC, aihc, the browser |
| Dependencies | aeson, text, containers, mtl | base |
| Extensions | `DataKinds`, `MonoLocalBinds`, `OverloadedStrings` | `OverloadedStrings` (GHC only) |
| Box type | `Node s "metro" '[ '[ ], '[ ]] '[ 'Bang]` | `Node s` |
| Signal type | `SigS 'Loop`, `SigS 'NoLoop` | `Sig` |
| Port | `out @1 t`, `inl @1 osc` | `out 1 t`, `inl 1 osc` |
| `trigger` | `trigger (TFloat :& TFloat :& HNil)` | `trigger [TFloat, TFloat]` |
| `gen` inputs | `gen @Stereo $ \(f :& g :& HNil) -> ... :& HNil` | `gen 2 (\[f, g] -> [...])` |
| Bad patchline | compile error | `build` returns `Left` |
| Loop in `msp` | compile error | `build` returns `Left` |
| Wrong number of `gen` inputs | compile error | pattern-match failure at run time |
| Box from another patcher | compile error | compile error |
| py2max | layout, validate, preview, `.amxd` | layout |
| Simulator (`Hs2Max.Sim`) | yes | no |

The same patch in each. A clock drives random notes into a two-input gen~ voice with a one-pole lowpass.

```haskell
-- hs2max
clock :: Patch s (Node s "metro" '[ '[ ], '[ ]] '[ 'Bang])
clock = O.toggle [] >- O.metro [250]

smooth :: SigS 'Loop -> SigS 'Loop
smooth x = feedback (\y -> x * 0.1 + y * 0.9)

patch :: Patch s ()
patch = do
  pitch <- clock >- O.random [12] >- O.plus [60] >- O.mtof []
  t <- trigger (TFloat :& TFloat :& HNil)
  osc <- gen @Stereo $ \(f :& g :& HNil) -> smooth (S.cycle f + S.cycle (g * 1.5)) * 0.2 :& HNil
  speakers <- O.ezdac_ []
  pitch ~> t
  t ~> osc
  out @1 t ~> inl @1 osc
  osc ~> speakers
  osc ~> inl @1 speakers
```

```haskell
-- hs2max-lite
clock :: Patch s (Node s)
clock = O.toggle [] >- O.metro [250]

smooth :: Sig -> Sig
smooth x = feedback (\y -> x * 0.1 + y * 0.9)

patch :: Patch s ()
patch = do
  pitch <- clock >- O.random [12] >- O.plus [60] >- O.mtof []
  t <- trigger [TFloat, TFloat]
  osc <- gen 2 (\[f, g] -> [smooth (S.cycle f + S.cycle (g * 1.5)) * 0.2])
  speakers <- O.ezdac_ []
  pitch ~> t
  t ~> osc
  out 1 t ~> inl 1 osc
  osc ~> speakers
  osc ~> inl 1 speakers
```

The imports are those of the first example; hs2max-lite imports `Hs2Max.Lite`, `Hs2Max.Lite.Objects` and `Hs2Max.Lite.Signal`. Adding `tick <- clock` and `tick ~> osc` to either is an error with the same text:

```text
Cannot connect metro outlet 0 (Bang) to gen.codebox~ inlet 0: it rejects Bang
```

hs2max reports it at compile time, at the line of the patchline. hs2max-lite reports it when `build` runs, with any other bad patchlines.

MicroHs is vendored in `vendor/MicroHs`, with `ghc-compat` in `vendor/ghc-compat`. The Makefile builds them on first use, so the lite targets need only a C compiler and no network.

The browser playground runs the MicroHs compiler as WebAssembly, with hs2max-lite embedded. You edit a patch, build it in the page, see the patcher drawn, and [play it](lite/README.md#playing-a-patch). `make web` needs [emscripten](https://emscripten.org) (`brew install emscripten`):

```sh
make web        # writes build/web
make serve-web  # open http://localhost:8000
```

## Development

```sh
make test   # includes must-not-compile cases (test/fail), py2max agreement, lite-spec
make build-aihc  # writes build/aihc/hs2max-demo and hs2max-probe with aihc -O2
make test-aihc   # spec and lite-spec built by aihc; aihc must reject test/fail
make test-mhs   # lite-spec under the vendored MicroHs
make hs2max-lite  # writes build/dist/hs2max-lite
make check-lite   # checks build/dist/hs2max-lite runs alone; reports size and timings
make demo-lite  # writes build/out/lite-synth.maxpat with MicroHs
make web    # writes build/web, the browser playground; needs emscripten
make test-web   # after make web: builds and plays each playground example (Node), then uses the page in headless Chrome
make test-player  # checks the playground's player against the Max recordings (Node)
make demo   # writes build/out/synth.maxpat and synth.svg via py2max
make probe  # writes build/out/probe.maxpat; open it in Max, then make test
make player-probe  # writes build/out/player-probe.maxpat; open it in Max, then make player-probe-fixture
make probe-fixture  # copy the recording's tested frames to test/data/probe.wav
make probe-vectors  # after make probe-fixture: rewrite test/data/probe-vectors.json from it
make gen    # regenerate bindings after a py2max upgrade
```

`make build-aihc` needs [aihc](https://github.com/ai-haskell-compiler/aihc#install) (an alternative haskell compiler, tested with 1.4.1), not GHC. aihc writes its dependency plan to `aihc.lock`. `make test-aihc` also needs GHC, which `spec` runs. aihc rejects every patch in `test/fail`, but its errors for a missing inlet or outlet are harder to read than GHC's. To run a binary outside make, put `py2max` on the PATH or set `HS2MAX_PY2MAX`.

The Makefile looks for py2max at `~/projects/personal/py2max`. Override it with `make test PY2MAX=/path/to/py2max`. Without py2max, `cabal test` runs everything except the py2max bridge tests, which report as pending.
