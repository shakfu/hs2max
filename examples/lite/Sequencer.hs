-- | A 16-step drum pattern sent as MIDI on channel 10: kick on steps 0
-- and 8, snare on 4 and 12, hi-hat on every even step. trigger fans the
-- step out right to left; select bangs once per matching step.
--
-- Run: hs2max-lite -r Sequencer.hs   (writes Sequencer.maxpat)
module Main (main) where

import Hs2Max.Lite
import qualified Hs2Max.Lite.Objects as O
import System.Exit (exitFailure)

-- | Steps that bang a General MIDI drum note into @notes@.
hits :: Source p => [Atom] -> String -> p s -> Node s -> Patch s ()
hits steps note step notes = do
  match <- select steps
  msg <- message note
  step ~> match
  mapM_ (\k -> out k match ~> msg) [0 .. length steps - 1]
  msg ~> notes

patch :: Patch s ()
patch = do
  step <- O.toggle [] >- O.metro [125] >- O.counter [15]
  fan <- trigger [TInt, TInt, TInt]
  notes <- O.makenote [100, 100]
  midi <- O.noteout [10]
  step ~> fan
  hits [0, 8] "36" (out 0 fan) notes
  hits [4, 12] "38" (out 1 fan) notes
  even' <- O.modulo [2]
  out 2 fan ~> even'
  hits [0] "42" even' notes
  out 0 notes ~> midi
  out 1 notes ~> inl 1 midi

main :: IO ()
main = either (\es -> mapM_ putStrLn es >> exitFailure) (writeMaxPat "Sequencer.maxpat") (build patch)
