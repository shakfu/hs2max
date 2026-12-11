-- | Write build/out/probe.maxpat. Opening it in Max writes build/out/probe.wav,
-- which @make test@ then checks against the simulator.
module Main (main) where

import Hs2Max (build)
import Hs2Max.Probe (probePatch)
import Hs2Max.Py2Max qualified as Py
import System.Directory (createDirectoryIfMissing, makeAbsolute)
import System.FilePath ((</>))

main :: IO ()
main = do
  py <- Py.py2maxFromEnv
  createDirectoryIfMissing True outDir
  wav <- makeAbsolute (outDir </> "probe.wav")
  let pat = outDir </> "probe.maxpat"
  Py.save py (Just "flow") pat (build (probePatch wav))
  Py.validate py pat >>= putStrLn . either ("validate: " <>) id
  putStrLn ("wrote " <> pat <> "; open it in Max to record " <> wav)
  where
    outDir = "build/out"
