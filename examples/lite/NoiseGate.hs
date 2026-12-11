-- | A noise gate on the audio input, in MSP. An envelope follower (slide~,
-- fast attack and slow release) opens the gate above a threshold. switch
-- runs as selector~ 2 and slide~ needs no loop, so msp accepts it.
--
-- Run: hs2max-lite -r NoiseGate.hs   (writes NoiseGate.maxpat)
module Main (main) where

import Hs2Max.Lite
import qualified Hs2Max.Lite.Objects as O
import qualified Hs2Max.Lite.Signal as S
import System.Exit (exitFailure)

-- | Rises in 10 samples, falls in 4410 (about 0.1 s at 44.1 kHz).
envelope :: Sig -> Sig
envelope x = S.slide 10 4410 (abs x)

noiseGate :: Sig -> Sig -> Sig
noiseGate threshold x = S.switch (S.gt (envelope x) threshold) x 0

patch :: Patch s ()
patch = do
  mic <- adc [1]
  gated <- msp "gate" 1 (\[x] -> [noiseGate 0.05 x])
  speakers <- O.ezdac_ []
  mic ~> gated
  gated ~> speakers
  gated ~> inl 1 speakers

main :: IO ()
main = either (\es -> mapM_ putStrLn es >> exitFailure) (writeMaxPat "NoiseGate.maxpat") (build patch)
