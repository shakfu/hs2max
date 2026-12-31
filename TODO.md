# TODO

## Correctness

- Measure `phasor~` when one step passes a whole number above 1. Add a probe at frequency `2 * samplerate`. `runMSP` currently keeps 1.0 there, but Max has only been measured at a phase of exactly 1.

- Decide whether to remove the `phasor` difference at phase exactly 1 (gen 0, MSP 1.0). Writing gen `phasor` by hand from a `History` would match MSP, but would replace Max's own operator.

- `feedbackN 0` and `delay (-1)` fail at runtime. A type-level `Nat` would reject them at compile time, at the cost of `@n` syntax.

- Compiling a 2000-term signal source with MicroHs takes 30 s. Not profiled.

## Coverage

- Add operators, each with a probe: `wrap`, `fold`, `scale`, `pow`, `exp`, `log`, `sin`, interpolating delay reads.

- `msp` rejects all loops. MSP can loop through a delay of at least one signal vector (`tapin~`/`tapout~`). A `'VectorLoop` index could allow that.

- The simulator runs at a fixed 48 kHz. Probes avoid this by feeding `samplerate / 4`. Expressions with absolute frequencies cannot be checked at other rates.

- The playground's player has no `adc~` or `noteout`. Objects with timing or memory (`metro`, `line~`, `counter`, `route`) are not compared with Max; they need a probe that records messages and their times.

- Noise matches Max only in range. A probe cannot check it sample by sample.

## Tooling

- Drop `vendor/patches/microhs-do-block.patch` once a vendored MicroHs has the fix (https://github.com/augustss/MicroHs/issues/588).

- File `docs/dev/issues/microhs-embedded-config-warning.md` upstream. Until fixed, `lite/dist/LiteMain.hs` passes `-q`.

- Sign and notarize the macOS release binary. It needs an Apple Developer ID certificate and secrets in the release workflow.

- Build a Windows release binary. MicroHs has a `src/runtime/windows` configuration; it is untested here.

- `make probe` needs a manual step: open the patch in Max. Max has no headless mode, so it cannot run in CI.

- Fix the existing test warnings: an incomplete pattern at `test/SignalSpec.hs:64`, and a shadowed `raw` at `test/Spec.hs:175`.

- The README tests do not check the README's `main`, its imports, or the list of 8 demo boxes.

## Not modelled

- Attribute names and values have no types. `py2max validate` checks them at runtime.

- Objects whose ports follow their content (`js`, `poly~`, `mc.*`) or unmodelled arguments (`expr`, `matrix~`) have no constructor. Use `raw`.

- The order of control fan-out from one outlet is not checked.
