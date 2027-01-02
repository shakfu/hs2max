# Probe vectors: Max recordings as test data

`test/data/probe-vectors.json` holds what Max 9 computed for the probe
expressions (`src/Hs2Max/Probe.hs`), with the graph each channel ran. Other
implementations of the same operators can rebuild each graph, run it on the
same inputs, and compare with the recording. `make probe-vectors` writes the
file from `test/data/probe.wav`; `make test` fails when it is stale.

## Format `hs2max-probe-vectors/1`

```text
{
  "format": "hs2max-probe-vectors/1",
  "samplerate": 48000,
  "length": 256,
  "inputs": [[...], [...], [...]],      # in1..in3, `length` samples each
  "channels": [
    {
      "name": "cycle/gen",
      "question": "cycle is a cosine starting at phase 0",
      "backend": "gen" | "msp",
      "output": 0,                      # index into graph.outputs
      "expect": "exact" | {"range": [lo, hi]},
      "graph": {"nodes": [...], "loops": [...], "outputs": [node ids]},
      "genexpr": "v1 = cycle(in2);\n...",   # gen channels only
      "recorded": [...]                 # `length` samples from Max
    }
  ]
}
```

Inputs, from sample 0:

- `in1`: an impulse, 1 then 0.
- `in2`: a quarter of the sample rate, constant.
- `in3`: a ramp, `0.25 * t - 4`.

## Graphs

`nodes` are in dependency order. Each has an `id` and an `op`:

| `op` | Fields | Value |
|-|-|-|
| `const` | `value` | the constant |
| `input` | `index` | input `index`, 1-based |
| `hist` | `loop` | the loop's `value` node, `delay` samples earlier; 0 before that |
| any other | `args` (node ids) | the operator applied to its arguments |

`loops` are `{"id", "delay", "value"}`: after each sample, node `value` is
stored for the `hist` nodes of loop `id`. Only gen graphs have loops.

A gen graph is what hs2max compiles to gen~ code; `genexpr` is that code.
Its operators mean the gen~ operators. An MSP graph compiles to MSP objects
one node each; its operators mean those objects.

| `op` | `args` | gen | MSP object |
|-|-|-|-|
| `add` `sub` `mul` | a, b | | `+~` `-~` `*~` (or `!-~`) |
| `div` | a, b | 0 when b is 0 | `/~` (or `!/~`), 0 when b is 0 |
| `min` `max` | a, b | | `minimum~` `maximum~` |
| `tanh` `abs` | x | | `tanh~` `abs~` |
| `sqrt` | x | NaN below 0; the graph clamps x to 0 first | `sqrt~`, 0 below 0 |
| `mtof` | m | 440 * 2^((m - 69) / 12) | `mtof~` |
| `clip` | x, lo, hi | hi when lo > hi | `clip~` |
| `gt` `lt` `eq` `neq` | a, b | 1 or 0 | `>~` `<~` `==~` `!=~` |
| `switch` | c, a, b | a where c is not 0, else b | (none: see `selector`) |
| `selector` | k, x1..xn | | `selector~ n`: input int(k); 0 at k <= 0; xn above n |
| `exp` `sin` `cos` `tan` | x | radians | `sinx~` `cosx~` `tanx~`; `exp` is a `pow~` |
| `log` | x | `ln`; the graph keeps x at 1e-30 or more first | `log~` |
| `pow` | a, b | a to the b, 0 where that is infinite or undefined | `pow~`, with b at the left inlet; the same rule |
| `floor` | x | | (none: `trunc`, less 1 where that rounded up) |
| `trunc` | x | | `trunc~` |
| `samplerate` | (none) | | (none: `mstosamps` of 1000) |
| `mstosamps` | x | | `mstosamps~` |
| `cycle` | f | cos(2 pi p) for phase p, then p advances by f / sr | `cycle~` |
| `phasor` | f | advances p by f / sr, wrapped into [0, 1), then outputs p | `phasor~`: outputs p, then advances; subtracts 1 once if p > 1, so it can output 1, and p grows without bound for f > sr |
| `noise` | (none); `seed` names the generator | in [-1, 1] | `noise~` |
| `delay` | x; `samples` n | x, n samples earlier | `delay~ n n` |
| `biquad` | x, a0, a1, a2, b1, b2 | (lowered to loops) | `biquad~`: y = a0 x + a1 x[-1] + a2 x[-2] - b1 y[-1] - b2 y[-2] |
| `slide` | x, up, down | (lowered to loops) | `slide~`: y = y[-1] + (x - y[-1]) / s, s = up when x rises else down; s below 1 acts as 1 |

Every phase starts at 0. In gen graphs a `phasor` is followed by a
one-sample `delay`, so the output matches `phasor~` except at a wrap.

## Comparing

- `exact`: sample i matches when `|want - got| <= 1e-4 * max(1, |want|)`, or
  both are NaN. The tolerance covers float32 storage and Max's table-lookup
  oscillators.
- `range`: every sample lies in `[lo, hi]` and not all are equal. Noise
  generators differ, so only the range is compared.

The playground's player has a second recording for objects outside these
expressions: [player-probe.md](player-probe.md).

## Provenance

Recorded by `make probe` in Max 9, at 48 kHz. The recording
starts at the stimulus impulse. Channel names end in the backend, and in
`/outK` for probes with three outputs. `outletX/msp/*` checks outlet order
in a patch: its outlet boxes are mirrored, so `outK` records output `3 - K`
of the same graph as `outletOrder/msp`.
