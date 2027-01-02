# hs2max-lite

Max/MSP patch generation in plain Haskell. It compiles under [MicroHs](https://github.com/augustss/MicroHs), which needs only a C compiler, and under GHC.

`hs2max-lite` names two things: this library, and an executable that bundles it with the MicroHs compiler and its `base` library. `hs2max-lite Synth.hs` compiles `Synth.hs` and runs its `main`, which writes the `.maxpat`. The executable needs no C compiler, Haskell toolchain or other files. See [Install](#install).

```haskell
{-# LANGUAGE OverloadedStrings #-}

import Hs2Max.Lite
import qualified Hs2Max.Lite.Objects as O

synth :: Patch s ()
synth = do
  on <- O.toggle []
  tick <- O.metro [250]
  notes <- O.random [12]
  pitch <- O.mtof []
  osc <- O.cycle_ []
  out' <- O.ezdac_ []
  on ~> tick
  tick ~> notes
  notes ~> pitch
  pitch ~> osc
  osc ~> out'
  osc ~> inl 1 out'

main :: IO ()
main = writePatch "synth.maxpat" synth
```

`writePatch` writes the file, or prints every error `build` found and exits 1. `build` and `writeMaxPat` do the two steps separately.

`OverloadedStrings` is needed under GHC for string arguments such as `O.print ["out"]`. MicroHs turns it on always.

More programs are in [examples/lite](../examples/lite/README.md).

## hs2max-lite and hs2max

[hs2max](../README.md) checks cords at compile time with type-level ports. hs2max-lite keeps each box's ports in a value and checks cords when `build` runs. The [hs2max README](../README.md#hs2max-and-hs2max-lite-compared) compares the two and shows the same patch in each.

## Install

Each release has the `hs2max-lite` executable in an archive for `linux-x86_64`, `linux-arm64` and `macos-universal` (arm64 and x86_64), with `SHA256SUMS`:

```text
curl -L https://github.com/shakfu/hs2max/releases/download/X.Y.Z/hs2max-lite-macos-universal.tar.gz | tar xz
./hs2max-lite-macos-universal/hs2max-lite Synth.hs
```

The Linux binaries are static. The macOS binary is not signed. macOS blocks it when a browser downloaded it; `curl` does not mark it, or run `xattr -d com.apple.quarantine hs2max-lite`. `make hs2max-lite` builds it for this machine, as `build/dist/hs2max-lite`.

### From source

MicroHs is vendored in `vendor/MicroHs`, at the commit in `vendor/MicroHs.ref`, with the patches in `vendor/patches`. `ghc-compat` is vendored in `vendor/ghc-compat`, at the version in `vendor/ghc-compat.version`. The hs2max Makefile builds it on first use, so `make test-mhs` needs only a C compiler. To install hs2max-lite for your own programs:

```text
make -C vendor/MicroHs install     # mhs, mcabal, mhs-lsp in ~/.mcabal/bin
(cd vendor/ghc-compat && mcabal install)
cd lite && mcabal install
mhs Synth.hs -r
```

`mcabal` needs `ghc-compat` for every package. `scripts/vendor.sh [MICROHS_REF [GHC_COMPAT_VERSION]]` replaces both vendored copies.

GHC: `cabal build hs2max-lite` from the hs2max root.

## REPL

`hs2max-lite` with no file starts the MicroHs REPL with `Hs2Max.Lite`, `Hs2Max.Lite.Objects as O`, `Hs2Max.Lite.Signal as S` and `Hs2Max.Lite.Dsp as D` imported. A definition entered there can be written at once:

```text
$ hs2max-lite
mhs> synth = do { t <- O.toggle []; m <- O.metro [250]; t ~> m }
mhs> writePatch "synth.maxpat" synth
```

`hs2max-lite -i Synth.hs` (or `--interactive`) also imports `Synth.hs`. Edit the file, then `:reload` and `writePatch` again. The REPL imports a file only if its module name matches the file name, so the examples use `module Pluck where`, not `module Main`. `hs2max-lite Pluck.hs` still runs its `main`. `:help` lists the REPL commands. `hs2max-lite --help` lists the options.

## What `build` checks

| Mistake | Error |
|-|-|
| `metro ~> cycle~` | `Cannot connect metro outlet 0 (Bang) to cycle~ inlet 0: it rejects Bang` |
| `out 1 metro` | `metro has no outlet 1 (it has 1)` |
| `inl 2 (dac [1, 2])` | `dac~ has no inlet 2 (it has 2)` |
| `ezdac~ ~> print` | `ezdac~ has no outlet 0 (it has 0)` |
| `trigger []` | `trigger needs at least one argument` |
| a bad cord in `[p fx]` | `p fx: Cannot connect ...` |

`build` lists every error, in the order made. Box names are checked by the compiler: `O.metr` does not compile. `toggle [1]` does not compile either, since UI boxes take attributes, not arguments.

## Boxes

- `O.metro [250]`, `O.print ["a b", 1.5]`: object boxes, one constructor per object in `Hs2Max.Lite.Objects`. Arguments are numbers and strings.

- `O.toggle [("fontsize", 14)]`: UI boxes take attributes.

- `message "bang"`, `comment "text"`, `props box [("bgcolor", ...)]`.

- `raw 2 1 "myext 1 2"`: an object hs2max-lite does not know, with 2 inlets and 1 outlet. Its cords are not checked.

- `a >- b`: run `a`, then add `b` and wire outlet 0 to inlet 0.

Ports that follow the arguments:

- `trigger [TBang, TInt]`: one outlet per argument, of its kind.

- `pack [0, 0.5]`, `unpack [0, 0.5, "x"]`: `unpack` emits an int, a float and anything.

- `route ["a", "b"]`, `select [1, 2]`: one outlet per match, plus one for the rest.

- `gate 3`, `dac [1, 2]`, `adc [1, 2]`.

## Subpatchers

A subpatcher is a function from its inlets to the outlets it exports. Its boxes cannot be used outside it: that is a compile error.

```haskell
fx :: Patch s (Node s)
fx = subpatcher "fx" [Signal, MFloat] $ \ins -> case ins of
  [sig, amt] -> do
    g <- O.times_ [0.5]
    sig ~> g
    amt ~> inl 1 g
    pure [out 0 g]
  _ -> pure []
```

An inlet declared `Signal` rejects bangs and lists. One declared `MFloat` takes only floats.

## Signal expressions

Sound is written as expressions over `Sig`, then compiled to a `gen~` codebox or an MSP subpatcher:

```haskell
import Hs2Max.Lite
import qualified Hs2Max.Lite.Objects as O
import qualified Hs2Max.Lite.Signal as S

-- Two detuned oscillators, soft-clipped.
voice :: Sig -> Sig
voice f = S.tanh ((S.cycle f + S.cycle (f * 1.005)) * 0.4)

-- One-pole lowpass: a one-sample loop, so gen~ only.
smooth :: Sig -> Sig
smooth x = feedback (\y -> x * 0.1 + y * 0.9)

synth :: Patch s ()
synth = do
  pitch <- O.toggle [] >- O.metro [250] >- O.random [12] >- O.plus [60] >- O.mtof []
  left <- gen 1 (\[f] -> [smooth (voice f)])
  right <- msp "voice" 1 (\[f] -> [voice (f * 0.5)])
  speakers <- O.ezdac_ []
  pitch ~> left
  pitch ~> right
  left ~> speakers
  right ~> inl 1 speakers
```

- `gen n f` and `msp name n f` take `n` signal inputs. `f` gets a list of `n` inputs and returns the outputs.

- Operators: `+ - * /`, `abs`, `negate`, and `S.cycle`, `S.phasor`, `S.noise`, `S.tanh`, `S.clip`, `S.biquad`, `S.slide`, `S.mtof`, `S.sqrt`, `S.min`, `S.max`, `S.delay`, `S.floor`, `S.samplerate`, the comparisons `S.gt`, `S.lt`, `S.eq` (1 or 0), and `S.switch c a b` (`a` where `c` is not 0, else `b`).

- Prelude's `exp`, `log`, `sin`, `cos`, `tan`, `sinh`, `cosh`, `pi` and `**` work on signals, in radians. `log` keeps its input at 1e-30 or more, and `**` gives 0 where the result is infinite or undefined.

- `S.feedbacks [1, 1] (\[a, b] -> ([a', b'], outs))` closes loops that read each other, one per delay. Use it for filters and oscillators with more than one state: nested `feedback` computes each state again for every other one.

- `feedback` and `S.feedbackN` close a loop through a one- or n-sample delay. MSP cannot run a loop shorter than its signal vector, so `msp` rejects loops; `gen` accepts them.

- Equal expressions are one signal: a reused expression becomes one box. `S.noise "a"` and `S.noise "b"` are two generators.

- `build` reports a loop in `msp`, `S.feedbackN 0`, a negative `S.delay`, `signum`, the inverse functions (`asin` to `atanh`), and an infinite or NaN constant.

- `S.rawGen 1 1 "out1 = in1 * 2;"`: a codebox with hand-written code, unchecked.

### DSP helpers

`Hs2Max.Lite.Dsp` has envelopes, filters, a saw and a reverb, written with the operators above:

```haskell
import Hs2Max.Lite
import qualified Hs2Max.Lite.Dsp as D

bass :: Sig -> Sig -> Sig
bass click f = D.low filtered * D.adsr 5 200 0.3 400 click
  where filtered = D.svf (200 + D.decay 90 click * 3000) 2 (D.saw f)
```

| Helper | Result | `msp` |
|-|-|-|
| `D.decay ms click` | jumps up to a click, falls to 1/e of it in `ms` | yes |
| `D.adsr a d s r gate` | rises to 1, falls to `s`, then to 0 when the gate ends | no |
| `D.hold trig x` | `x` where `trig` is not 0, else the last value held | no |
| `D.rising x` | 1 on the sample where `x` rises above 0 | yes |
| `D.wrap lo hi x` | `x` moved into a range by whole steps | yes |
| `D.saw f` | a sawtooth with less aliasing than `S.phasor f * 2 - 1` | yes |
| `D.onePole hz x` | a lowpass, 6 dB per octave | yes |
| `D.svf hz q x` | a filter to sweep: `D.low`, `D.band` and `D.high` of the result | no |
| `D.lowpass hz q x`, `D.highpass`, `D.bandpass`, `D.notch` | [Audio EQ Cookbook](https://www.w3.org/TR/audio-eq-cookbook/) filters | yes |
| `D.peak hz q db x` | raises or lowers a band | yes |
| `D.pan p x` | left and right with equal power; `p` from 0 to 1 | yes |
| `D.fdn delays ms hz x` | a reverb: one output per delay line, 60 dB down after `ms` | no |
| `D.feedback2` | `S.feedbacks [1, 1]` with pairs | no |

- Times are in ms, and frequencies in Hz. Both can be signals, and hold at any sample rate.

- `lowpass`, `highpass`, `bandpass`, `notch` and `peak` are the exception: each is one `biquad~` in MSP, so its frequency is a number, and right at 48 kHz only. Use `svf` in `gen`.

- In `msp`, `decay` and `onePole` take about 7 boxes each, which compute the coefficient from the sample rate.

- hs2max has the same helpers in `Hs2Max.Dsp`.

A list pattern such as `\[f] ->` fails at run time when `n` does not match it. GHC warns about it under `-Wall` (`-Wincomplete-uni-patterns`).

This module is a port of hs2max's `Hs2Max.Signal`. hs2max's simulator and Max probes test the shared compiler; see the [hs2max README](../README.md#simulator).

## Large patches

MicroHs compiles a long `do` block slowly. Compile time grows close to n^2 in the number of binds:

| Boxes | One `do` block | Blocks of 50 |
|-|-|-|
| 100 | 1.4 s | 1.1 s |
| 500 | 22.9 s | 3.5 s |
| 1000 | 102 s | 6.9 s |

Keep each `do` block to about 100 boxes. Each function takes the box to wire from and returns its last box:

```haskell
section :: Node s -> Patch s (Node s)
section from = do
  a <- O.plus [1]
  b <- O.mtof []
  from ~> a
  a ~> b
  pure b

patch :: Patch s ()
patch = do
  start <- O.toggle []
  end <- section start >>= section >>= section
  out' <- O.print []
  end ~> out'
```

The playground uses the same compiler and has the same limit. Stock MicroHs grows close to n^3 (500 boxes: 219 s); hs2max's MicroHs carries a fix (`vendor/patches/microhs-do-block.patch`). The measurements are in [docs/dev/native-lite-heap.md](../docs/dev/native-lite-heap.md); the upstream report is [docs/dev/issues/microhs-do-block-desugar.md](../docs/dev/issues/microhs-do-block-desugar.md).

## Layout

`build` places boxes on py2max's default grid. It does not use box sizes, so a large codebox can overlap its neighbour. On a machine with [py2max](https://github.com/shakfu/py2max), `Hs2Max.Lite.Py2Max.save` lays a patch out:

```haskell
import Hs2Max.Lite
import Hs2Max.Lite.Py2Max (save)

writeLaidOut :: MaxPat -> IO ()
writeLaidOut = save ["py2max"] (Just "flow") "synth.maxpat"
```

## Browser

`lite/web/index.html` is a playground: edit `Patch.hs`, build it in the page, and see the patcher drawn. Build errors are listed beside the code, with a link to the line. The page runs the MicroHs compiler as WebAssembly, with hs2max-lite embedded, so nothing is sent to a server. A build takes about 1 s. The page loads only its own files: the Ace editor and the Lato and JetBrains Mono fonts are in `lite/web/vendor`, with their licenses.

```text
make web         # writes build/web: index.html, player.js, mhs-hs2max.js, mhs-hs2max.wasm (1.9 MB)
make serve-web   # http://localhost:8000
```

`make web` needs emscripten. It installs MicroHs and its packages in `build/mcabal`, not `~/.mcabal`. It needs no network.

- Arrange, on by default, places boxes in rows by signal flow, in the drawing and in the saved file. The browser has no py2max to lay the patch out.

- Save writes `patch.maxpat`. Copy JSON puts the patch on the clipboard; in Max, File > New From Clipboard opens it.

- Drag the bar between the panes, or focus it and use the arrow keys, to resize them. Double-click resets the split. The page remembers it.

- `make test-web` builds each example of the page, and of `examples/lite`, with the browser compiler, and plays it, under Node. It then runs `make test-page`, which loads the page in headless Chrome, plays a patch and uses its boxes. Set `CHROME` to the browser's path if it is not found.

### Playing a patch

Play runs the built patch in the page; Max is not needed. `lite/web/player.js` reads the same JSON that Save writes and runs it in an [AudioWorklet](https://developer.mozilla.org/en-US/docs/Web/API/AudioWorklet), at 48 kHz.

- Toggles, buttons, messages, number boxes, sliders, `gain~` and `ezdac~` in the drawing work while a patch plays. `print` writes below the drawing.

- Play switches on a toggle that drives a `metro` and has no cord into it. In Max you click it.

- Build while playing restarts with the new patch. If the build fails, the old one plays on.

- Volume belongs to the page, not to the patch.

The player knows these objects. It lists any other box in the patch by name, and that box does nothing.

| | Objects |
|-|-|
| Interface | `toggle` `button` `message` `number` `flonum` `slider` `dial` `gain~` |
| Control | `loadbang` `loadmess` `metro` `delay` `random` `drunk` `counter` `trigger` `select` `route` `gate` `switch` `pack` `pak` `unpack` `int` `float` `change` `split` `togedge` `prepend` `append` `line` `makenote` `zl.lookup` `print` `send` `receive` |
| Math | `+` `-` `*` `/` `%` `!-` `!/` `==` `!=` `<` `>` `<=` `>=` `&&` `\|\|` `minimum` `maximum` `abs` `sqrt` `pow` `mtof` `ftom` `dbtoa` `atodb` `clip` `scale` |
| Signal sources | `cycle~` `phasor~` `saw~` `rect~` `tri~` `noise~` `pink~` `click~` `line~` `sig~` |
| Signal math | `+~` `-~` `*~` `/~` `%~` `!-~` `!/~` `>~` `<~` `==~` `!=~` `>=~` `<=~` `minimum~` `maximum~` `abs~` `sqrt~` `pow~` `tanh~` `cos~` `sinx~` `cosx~` `tanx~` `log~` `mstosamps~` `trunc~` `mtof~` `ftom~` `dbtoa~` `atodb~` `clip~` `selector~` `gate~` |
| Signal memory | `delay~` `tapin~` `tapout~` `biquad~` `onepole~` `lores~` `slide~` `rampsmooth~` `delta~` `sah~` `snapshot~` |
| Output, gen | `dac~` `ezdac~` (channels 1 and 2), `gen.codebox~`, and `p` subpatchers |

- `gen` and `msp` expressions always play. Their operators match Max's recordings in [probe-vectors.json](../docs/dev/probe-vectors.md). The math objects, the filters and most gen operators match a [second recording](../docs/dev/player-probe.md). `make test-player` checks both. The other objects follow their Max reference pages and have not been compared with Max. While a patch plays, the page names those it uses, and any gen operator without a recording.

- There is no microphone (`adc~`) and no MIDI (`noteout`), so `NoiseGate.hs` and `Sequencer.hs` are silent here.

- `S.rawGen` code can use `History`, `Delay`, `Param`, `if`/`else` and the common GenExpr operators. The player names an operator it lacks.

- `metro` and `line~` are sample accurate. Max starts them at a signal vector. The page says so when a patch uses them.

- `saw~`, `rect~` and `tri~` match Max in level and phase. Their corners are rounded with a shorter curve.

- The shortest `tapout~` delay is 64 samples. In Max it is the signal vector size.

- Tempo-relative times such as `4n` are not played. The page names the box and the time it uses instead.

## Development

From the hs2max root:

- `make test`: GHC tests, including `lite-spec` and the checks that lite and hs2max write the same JSON.

- `make test-mhs`: `lite-spec` under the vendored MicroHs, and the scope-escape case must not compile.

- `make demo-lite`: writes `build/out/lite-synth.maxpat` with MicroHs.

- `make gen`: regenerates `Hs2Max.Lite.Objects` with hs2max's objects.
