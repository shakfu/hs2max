-- | Write the demo patch (MaxGen.Demo); py2max lays it out, validates it and
-- renders an SVG. Run it with MAXGEN_PY2MAX set (see the Makefile).
module Main (main) where

import MaxGen (build)
import MaxGen.Demo (synth)
import MaxGen.Py2Max qualified as Py
import System.Directory (createDirectoryIfMissing)
import System.FilePath ((</>))

main :: IO ()
main = do
  py <- Py.py2maxFromEnv
  createDirectoryIfMissing True outDir
  Py.save py (Just "flow") (outDir </> "synth.maxpat") (build synth)
  Py.validate py (outDir </> "synth.maxpat") >>= either fail putStr
  Py.preview py (outDir </> "synth.maxpat") (outDir </> "synth.svg")
  putStrLn ("wrote " <> outDir </> "synth.maxpat and synth.svg")
  where
    outDir = "build/out"
