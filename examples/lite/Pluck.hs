-- | Two Karplus-Strong strings, plucked by a metro. Each string is a loop
-- through a d-sample delay, averaged with the previous sample so the tone
-- decays; its pitch is about samplerate / (d + 0.5). The loop is gen only.
--
-- Run: maxgen-lite -r Pluck.hs   (writes Pluck.maxpat)
module Main (main) where

import MaxGen.Lite
import qualified MaxGen.Lite.Objects as O
import qualified MaxGen.Lite.Signal as S
import System.Exit (exitFailure)

string :: Int -> Sig -> Sig
string d excite = S.feedbackN d (\y -> excite + (y + S.delay 1 y) * 0.498)

patch :: Patch s ()
patch = do
  tick <- O.toggle [] >- O.metro [400]
  pluck <- O.click_ []
  -- 109 and 73 samples: about 438 and 653 Hz at 48 kHz
  strings <- gen 1 (\[x] -> [string 109 x, string 73 x])
  speakers <- O.ezdac_ []
  tick ~> pluck
  pluck ~> strings
  out 0 strings ~> speakers
  out 1 strings ~> inl 1 speakers

main :: IO ()
main = either (\es -> mapM_ putStrLn es >> exitFailure) (writeMaxPat "Pluck.maxpat") (build patch)
