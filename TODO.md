# TODO

## Correctness

- Measure `phasor~` when one step passes a whole number above 1. Add a probe at frequency `2 * samplerate`. `runMSP` currently keeps 1.0 there, but Max has only been measured at a phase of exactly 1.

- Decide whether to remove the `phasor` difference at phase exactly 1 (gen 0, MSP 1.0). Writing gen `phasor` by hand from a `History` would match MSP, but would replace Max's own operator.

- `feedbackN 0` and `delay (-1)` fail at runtime. A type-level `Nat` would reject them at compile time, at the cost of `@n` syntax.

- The compiler walks the expanded expression tree. A value reused many levels deep is walked once per use, which is exponential in the worst case. Observable sharing (`StableName`) or an explicit `share` would fix it.

## Coverage

- Add operators, each with a probe: `wrap`, `fold`, `scale`, `pow`, `exp`, `log`, `sin`, comparisons, `selector`/`?:`, interpolating delay reads.

- `msp` rejects all loops. MSP can loop through a delay of at least one signal vector (`tapin~`/`tapout~`). A `'VectorLoop` index could allow that.

- The simulator runs at a fixed 48 kHz. Probes avoid this by feeding `samplerate / 4`. Expressions with absolute frequencies cannot be checked at other rates.

- Noise matches Max only in range. A probe cannot check it sample by sample.

## Tooling

- File `docs/dev/issues/microhs-do-block-desugar.md` upstream: a `do` block compiles in near-cubic time (500 boxes: 219 s).

- File `docs/dev/issues/microhs-embedded-config-warning.md` upstream. Until fixed, the release binary passes `-q`, or every run prints an `mhs.conf` warning on stdout.

- `make probe` needs a manual step: open the patch in Max. Max has no headless mode, so it cannot run in CI.

- Fix the existing test warnings: an incomplete pattern at `test/SignalSpec.hs:64`, and a shadowed `raw` at `test/Spec.hs:175`.

- The README tests do not check the README's `main`, its imports, or the list of 8 demo boxes.

## Not modelled

- Attribute names and values have no types. `py2max validate` checks them at runtime.

- Objects whose ports follow their content (`js`, `poly~`, `mc.*`) or unmodelled arguments (`expr`, `matrix~`) have no constructor. Use `raw`.

- The order of control fan-out from one outlet is not checked.
