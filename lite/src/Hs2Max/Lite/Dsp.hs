-- | DSP helpers over the signal operators, written once for
-- "Hs2Max.Lite.Signal" and hs2max's @Hs2Max.Signal@. Import it qualified:
--
-- > import qualified Hs2Max.Lite.Dsp as D
-- > bass click f = D.low (D.svf (200 + D.decay 90 click * 3000) 2 (D.saw f)) * D.decay 250 click
--
-- A 'Dsp' helper works in @gen@ and @msp@. A 'DspLoop' helper closes a
-- feedback loop, so it works in @gen@ only.
--
-- Times are in ms and frequencies in Hz. They can be signals, and hold at
-- any sample rate. The cookbook filters are the exception: see 'lowpass'.
module Hs2Max.Lite.Dsp
  ( -- * Backends
    Dsp (..)
  , DspLoop (..)
  , feedback2
    -- * Control
  , decay
  , adsr
  , hold
  , rising
  , wrap
    -- * Oscillators
  , saw
    -- * Filters
  , onePole
  , Svf (..)
  , svf
  , lowpass
  , highpass
  , bandpass
  , notch
  , peak
    -- * Space
  , pan
  , fdn
  ) where

import Prelude hiding (floor, max, min)
import qualified Prelude as P

-- | The operators the helpers use. Each means what it does in
-- "Hs2Max.Lite.Signal".
class Floating s => Dsp s where
  samplerate :: s
  phasor, floor :: s -> s
  delay :: Int -> s -> s
  min, max, gt, lt :: s -> s -> s
  switch, slide :: s -> s -> s -> s
  biquad :: Double -> Double -> Double -> Double -> Double -> s -> s

class Dsp s => DspLoop s where
  feedback :: (s -> s) -> s
  feedbacks :: [Int] -> ([s] -> ([s], [s])) -> [s]

-- | Two one-sample loops that read each other: from both values one sample
-- earlier, the next values and the results.
feedback2 :: DspLoop s => ((s, s) -> ((s, s), [s])) -> [s]
feedback2 f = feedbacks [1, 1] step
  where
    step ys = ([a, b], outs)
      where ((a, b), outs) = f (head ys, ys !! 1)

-- | How much of the distance to its target a one-pole filter covers per
-- sample, at @w@ radians per second.
rate :: Dsp s => s -> s
rate w = 1 - exp (negate w / samplerate)

-- | 'rate' for a time constant in ms. Times below 1e-5 ms act as
-- that, which is at once.
rateMs :: Dsp s => s -> s
rateMs ms = rate (1000 / max ms 1e-5)

-- | @decay ms click@ jumps up to a click, then falls to 1/e of it in @ms@.
-- It is a 'slide', not a loop, so MSP can run it.
decay :: Dsp s => s -> s -> s
decay ms = slide 1 (1 / rateMs ms)

-- | @adsr attack decay sustain release gate@, times in ms. While @gate@ is
-- above 0 it rises to 1, then falls to @sustain@; then it falls to 0. A fall
-- is exponential and is 99% done in its time.
adsr :: DspLoop s => s -> s -> s -> s -> s -> s
adsr attack fall sustain release gate = head (feedback2 step)
  where
    on = gt gate 0
    starts = rising gate
    -- an attack aims at 1.2 and stops at 1, so it arrives
    up = rateMs (attack / log 6)
    down = rateMs (fall / log 100)
    off = rateMs (release / log 100)
    step (level, attacking) = ((level', attacking'), [level'])
      where
        attacking' = on * switch starts 1 (attacking * lt level 1)
        target = switch attacking' 1.2 (on * sustain)
        speed = switch attacking' up (switch on down off)
        level' = min 1 (level + (target - level) * speed)

-- | @hold trig x@ is @x@ where @trig@ is not 0, else the last value held.
hold :: DspLoop s => s -> s -> s
hold trig x = feedback (\y -> switch trig x y)

-- | 1 on the sample where the input rises above 0.
rising :: Dsp s => s -> s
rising x = gt (gt x 0) (delay 1 (gt x 0))

-- | @wrap lo hi x@ moves @x@ into @lo@ to @hi@ by whole steps of @hi - lo@.
wrap :: Dsp s => s -> s -> s -> s
wrap lo hi x = x - floor ((x - lo) / (hi - lo)) * (hi - lo)

-- | A sawtooth from -1 to 1 at a frequency in Hz. Its jump is rounded over
-- two samples (polyBLEP), which lowers aliasing.
saw :: Dsp s => s -> s
saw f = 2 * p - 1 - switch (lt p dt) (after (p / dt)) (switch (gt p (1 - dt)) (before ((p - 1) / dt)) 0)
  where
    p = phasor f
    dt = abs f / samplerate
    after t = t * (2 - t) - 1
    before t = t * (t + 2) + 1

-- | @onePole hz x@: a lowpass of 6 dB per octave. Like 'decay', a 'slide'.
onePole :: Dsp s => s -> s -> s
onePole hz = slide k k
  where k = 1 / rate (2 * pi * max hz 0.001)

-- | The outputs of 'svf'. @low + high@ is a notch.
data Svf s = Svf {low, band, high :: s}

-- | @svf hz q x@: a lowpass, a bandpass with a gain of 1 at its center, and
-- a highpass, 12 dB per octave. Both @hz@ and @q@ can move at audio rate.
-- 0.707 is the @q@ with no peak; values below 0.01 act as 0.01. Frequencies
-- stop at 0.49 of the sample rate.
-- <https://cytomic.com/files/dsp/SvfLinearTrapOptimised2.pdf>
svf :: DspLoop s => s -> s -> s -> Svf s
svf hz q x = Svf (outs !! 1) (k * head outs) (x - k * head outs - outs !! 1)
  where
    g = tan (pi * min (max hz 0 / samplerate) 0.49)
    k = 1 / max q 0.01
    a = 1 / (1 + g * (g + k))
    outs = feedback2 step
    step (s1, s2) = ((2 * v1 - s1, 2 * v2 - s2), [v1, v2])
      where
        v1 = a * (s1 + g * (x - s2))
        v2 = s2 + g * v1

-- | Filters from the Audio EQ Cookbook, 12 dB per octave, at a frequency in
-- Hz and a Q. 'bandpass' has a gain of 1 at its center. Each is one
-- @biquad~@ in MSP, whose coefficients are numbers: they cannot move, and
-- assume 48 kHz. 'svf' has neither limit. Frequencies stop at 23.5 kHz.
-- <https://www.w3.org/TR/audio-eq-cookbook/>
lowpass, highpass, bandpass, notch :: Dsp s => Double -> Double -> s -> s
lowpass hz q = cookbook hz q (\c _ -> ((1 - c) / 2, 1 - c, (1 - c) / 2)) 1
highpass hz q = cookbook hz q (\c _ -> ((1 + c) / 2, -(1 + c), (1 + c) / 2)) 1
bandpass hz q = cookbook hz q (\_ a -> (a, 0, -a)) 1
notch hz q = cookbook hz q (\c _ -> (1, -2 * c, 1)) 1

-- | @peak hz q db@ raises or lowers a band by @db@ decibels.
peak :: Dsp s => Double -> Double -> Double -> s -> s
peak hz q db = cookbook hz q (\c a -> (1 + a * g, -2 * c, 1 - a * g)) g
  where g = 10 ** (db / 40)

-- | A biquad from its numerator, given cos w and alpha. The denominator is
-- the one all these filters share, with alpha divided by @g@.
cookbook :: Dsp s => Double -> Double -> (Double -> Double -> (Double, Double, Double)) -> Double -> s -> s
cookbook hz q numerator g = biquad (b0 / a0) (b1 / a0) (b2 / a0) (-2 * c / a0) ((1 - a / g) / a0)
  where
    w = 2 * pi * P.min (hz / 48000) 0.49
    c = cos w
    a = sin w / (2 * q)
    a0 = 1 + a / g
    (b0, b1, b2) = numerator c a

-- | @pan p x@ is left and right, from left at 0 to right at 1, with equal
-- power.
pan :: Dsp s => s -> s -> (s, s)
pan p x = (x * sqrt (1 - p), x * sqrt p)

-- | @fdn delays ms hz x@, a feedback delay network: the input goes round
-- delay lines, in samples, that all feed each other. Gives each line's
-- output; sum some for each side. Echoes fall by 60 dB in @ms@, and faster
-- above @hz@. Lengths with no common factor sound smoothest.
-- <https://ccrma.stanford.edu/~jos/pasp/FDN_Reverberation.html>
fdn :: DspLoop s => [Int] -> s -> s -> s -> [s]
fdn delays ms hz x = feedbacks delays step
  where
    step ys = ([x + y - shared | y <- kept], ys)
      where
        kept = [onePole hz y * fall d | (d, y) <- zip delays ys]
        shared = sum kept * (2 / fromIntegral (length delays)) -- a Householder matrix: it keeps the energy
    fall d = exp (fromIntegral d * (-1000) * log 1000 / (max ms 0.001 * samplerate))
