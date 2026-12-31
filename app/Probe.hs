-- | Write build/out/probe.maxpat. Opening it in Max writes build/out/probe.wav,
-- which @make test@ then checks against the simulator.
--
-- @hs2max-probe player@ writes build/out/player-probe.maxpat, which records
-- build/out/player-probe.wav for the playground's player (PlayerProbe).
--
-- @hs2max-probe vectors IN.wav OUT.json@ writes a recording as test data
-- for other implementations (docs/dev/probe-vectors.md).
module Main (main) where

import Data.Aeson qualified as A
import Data.ByteString qualified as B
import Hs2Max (Patch, build)
import Hs2Max.Probe (probePatch, readWav, vectors)
import Hs2Max.Py2Max qualified as Py
import PlayerProbe (playerProbe)
import System.Directory (createDirectoryIfMissing, makeAbsolute)
import System.Environment (getArgs)
import System.Exit (die)
import System.FilePath ((</>))

main :: IO ()
main =
  getArgs >>= \case
    [] -> patch "probe" probePatch
    ["player"] -> patch "player-probe" playerProbe
    ["vectors", wav, out] -> do
      v <- either die pure . (>>= vectors) . readWav =<< B.readFile wav
      A.encodeFile out v
      putStrLn ("wrote " <> out)
    _ -> die "usage: hs2max-probe [player | vectors IN.wav OUT.json]"

patch :: String -> (forall s. FilePath -> Patch s ()) -> IO ()
patch name body = do
  py <- Py.py2maxFromEnv
  createDirectoryIfMissing True outDir
  wav <- makeAbsolute (outDir </> name <> ".wav")
  let pat = outDir </> name <> ".maxpat"
  Py.save py (Just "flow") pat (build (body wav))
  Py.validate py pat >>= putStrLn . either ("validate: " <>) id
  putStrLn ("wrote " <> pat <> "; open it in Max to record " <> wav)
  where
    outDir = "build/out"
