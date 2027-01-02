-- | A subtractive bass from the helpers in Hs2Max.Lite.Dsp. Each click
-- opens a filter, which then falls shut, and starts an envelope for the
-- volume. The filter and hold keep state in loops, so gen only.
--
-- Run: hs2max-lite Subtractive.hs   (writes Subtractive.maxpat)
module Subtractive where

import Hs2Max.Lite
import qualified Hs2Max.Lite.Dsp as D
import qualified Hs2Max.Lite.Objects as O
import qualified Hs2Max.Lite.Signal as S

bass :: Sig -> Sig -> Sig
bass click note = D.low (D.svf cutoff 3 osc) * D.decay 250 click * 0.4
  where
    f = S.mtof (D.hold click note)
    osc = D.saw f + D.saw (f * 1.006) * 0.5
    cutoff = 150 + D.decay 70 click * 4000

patch :: Patch s ()
patch = do
  tick <- O.toggle [] >- O.metro [180]
  order <- trigger [TBang, TBang] -- right to left: the note, then the click
  note <- O.random [12]
  low <- O.plus [36]
  click <- O.click_ []
  sound <- gen 2 (\[c, n] -> let (l, r) = D.pan 0.4 (bass c n) in [l, r])
  speakers <- O.ezdac_ []
  tick ~> order
  out 1 order ~> note
  note ~> low
  low ~> inl 1 sound
  out 0 order ~> click
  click ~> sound
  sound ~> speakers
  out 1 sound ~> inl 1 speakers

main :: IO ()
main = writePatch "Subtractive.maxpat" patch
