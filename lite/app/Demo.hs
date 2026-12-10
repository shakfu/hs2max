-- | Random notes through two voices, written to build/out/lite-synth.maxpat:
-- gen~ with a lowpass loop on the left, MSP an octave down on the right.
-- The same patch as MaxGen.Demo. Run: make demo-lite
module Main (main) where

import MaxGen.Lite
import qualified MaxGen.Lite.Objects as O
import qualified MaxGen.Lite.Signal as S
import System.Exit (exitFailure)

-- Two detuned oscillators, soft-clipped. Usable in either backend.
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

main :: IO ()
main = case build synth of
  Left errs -> mapM_ putStrLn errs >> exitFailure
  Right mp -> writeMaxPat "build/out/lite-synth.maxpat" mp
