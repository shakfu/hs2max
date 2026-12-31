# Player probe: one patch, run by Max and by the player

`app/PlayerProbe.hs` writes a patch that sends test signals and messages
through objects of the playground's player and records each result with
`record~`. The player reads `.maxpat` files, so `make test-player` runs the
same patch in it and compares every channel. No model of Max is needed, unlike
[probe-vectors.json](probe-vectors.md), where each channel has a graph.

## Recording

1. `make player-probe` writes `build/out/player-probe.maxpat`.
2. Open it in Max. It is silent, and writes `build/out/player-probe.wav`
   within a few seconds.
3. `make player-probe-fixture` copies the patch and the frames compared to
   `test/data`.
4. `make test-player`. It prints the lists `MEASURED` and `MEASURED_GEN` in
   `lite/web/player.js` should hold when they change.

The current recording is from Max 9.2.2 at 48 kHz, with a signal vector of
512 samples.

## What a match shows

- A sample matches within `1e-4 * max(1, |want|)`.
- Control objects are read through `sig~`, so only the last number they send
  is compared. Objects with memory (`counter`, `change`, sliders) get one
  message, which does not show their other behavior: the page still lists them
  as not compared.
- `saw~`, `rect~` and `tri~` are compared over one 100 Hz period, less its
  mean: 90% of the samples must lie within 0.06. The five channels that record
  them at 1 kHz are not compared, because the corners fill the period.

## What Max does where the reference page does not say

- `scale` with an exponent `c > 1` in classic mode, the default, gives
  `out_low + (out_high - out_low) * c^k`, where
  `k = sign(hi - lo) * (x + |lo| - |hi - lo|)` for the input range `lo..hi`.
  This is fitted to recorded values for 13 ranges. An input of 0 gave
  `out_low` instead for the ranges that start at 0, which the player does
  too, and for `20 10`, which is unexplained and where the player differs. An exponent of 1 or less is linear.
- An int `/` with divisor 0 divides by 1. A float one gives 0.
- `pow`, in gen and `pow~`, gives 0 where the result is infinite or undefined.
  The control `pow` gives NaN.
- `saw~`, `rect~` and `tri~` swing between -0.5 and 0.5, and settle around 0
  over about 0.1 s.
- A codebox has only the inlets its code reads. Max deletes cords to others.
