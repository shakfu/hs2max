-- | A three-note organ chord. Each voice sums the first 8 harmonics at
-- 1/k amplitude, written as a Haskell list; mapM makes one MSP voice per
-- note. The patch is built by Haskell, not drawn: change the list, rerun.
--
-- Run: maxgen-lite -r Additive.hs   (writes Additive.maxpat)
module Main (main) where

import MaxGen.Lite
import qualified MaxGen.Lite.Objects as O
import qualified MaxGen.Lite.Signal as S
import System.Exit (exitFailure)

organ :: Sig -> Sig
organ f = foldr1 (+) (map partial [1 .. 8]) * 0.05
  where
    partial :: Int -> Sig
    partial k = S.cycle (f * fromIntegral k) / fromIntegral k

-- | A voice playing MIDI note @n@ from load.
voice :: Int -> Patch s (Node s)
voice n = do
  pitch <- O.loadbang [] >- message (show n) >- O.mtof []
  v <- msp ("organ " ++ show n) 1 (\[f] -> [organ f])
  pitch ~> v
  pure v

patch :: Patch s ()
patch = do
  voices <- mapM voice [60, 64, 67]
  speakers <- dac [1, 2]
  mapM_ (\v -> do { v ~> speakers; v ~> inl 1 speakers }) voices

main :: IO ()
main = either (\es -> mapM_ putStrLn es >> exitFailure) (writeMaxPat "Additive.maxpat") (build patch)
