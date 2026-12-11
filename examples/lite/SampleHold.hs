-- | Random notes from a sample-and-hold. Noise is held each time a phasor
-- wraps, scaled to MIDI notes 48 to 72, and played by a sine. The hold is
-- a loop that keeps its value until the next wrap, so gen only.
--
-- Run: maxgen-lite -r SampleHold.hs   (writes SampleHold.maxpat)
module Main (main) where

import MaxGen.Lite
import qualified MaxGen.Lite.Objects as O
import qualified MaxGen.Lite.Signal as S
import System.Exit (exitFailure)

-- | @x@ where @trig@ is not 0, else the value held one sample earlier.
hold :: Sig -> Sig -> Sig
hold trig x = feedback (\y -> S.switch trig x y)

-- | 1 on the sample where a phasor wraps: it falls below its previous value.
wraps :: Sig -> Sig
wraps p = S.lt p (S.delay 1 p)

notes :: Sig -> Sig
notes rate = S.cycle (S.mtof (hold (wraps (S.phasor rate)) (S.noise "sh") * 12 + 60)) * 0.2

patch :: Patch s ()
patch = do
  rate <- O.loadbang [] >- message "4" >- O.flonum []
  sh <- gen 1 (\[r] -> [notes r])
  speakers <- O.ezdac_ []
  rate ~> sh
  sh ~> speakers
  sh ~> inl 1 speakers
  comment "notes per second"

main :: IO ()
main = either (\es -> mapM_ putStrLn es >> exitFailure) (writeMaxPat "SampleHold.maxpat") (build patch)
