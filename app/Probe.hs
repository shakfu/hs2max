-- | Write build/out/probe.maxpat. Opening it in Max writes build/out/probe.wav,
-- which @make test@ then checks against the simulator.
--
-- @hs2max-probe vectors IN.wav OUT.json@ writes a recording as test data
-- for other implementations (docs/dev/probe-vectors.md).
module Main (main) where

import Data.Aeson qualified as A
import Data.ByteString qualified as B
import Hs2Max (build)
import Hs2Max.Probe (probePatch, readWav, vectors)
import Hs2Max.Py2Max qualified as Py
import System.Directory (createDirectoryIfMissing, makeAbsolute)
import System.Environment (getArgs)
import System.Exit (die)
import System.FilePath ((</>))

main :: IO ()
main =
  getArgs >>= \case
    [] -> patch
    ["vectors", wav, out] -> do
      v <- either die pure . (>>= vectors) . readWav =<< B.readFile wav
      A.encodeFile out v
      putStrLn ("wrote " <> out)
    _ -> die "usage: hs2max-probe [vectors IN.wav OUT.json]"

patch :: IO ()
patch = do
  py <- Py.py2maxFromEnv
  createDirectoryIfMissing True outDir
  wav <- makeAbsolute (outDir </> "probe.wav")
  let pat = outDir </> "probe.maxpat"
  Py.save py (Just "flow") pat (build (probePatch wav))
  Py.validate py pat >>= putStrLn . either ("validate: " <>) id
  putStrLn ("wrote " <> pat <> "; open it in Max to record " <> wav)
  where
    outDir = "build/out"
