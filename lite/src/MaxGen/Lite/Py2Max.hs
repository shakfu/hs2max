-- | Lay out a patch with the py2max CLI. Native only: a browser has no
-- processes.
module MaxGen.Lite.Py2Max
  ( save
  ) where

import Control.Exception (finally)
import MaxGen.Lite.Core (MaxPat, writeMaxPat)
import System.Directory (removeFile)
import System.Process (callProcess)

-- | Write @dest@ through @py2max optimize@. @cmd@ runs py2max, e.g.
-- @["py2max"]@ or @["uv", "run", "--project", "../py2max", "py2max"]@.
-- @layout@ names a py2max layout manager (@flow@, @grid@, ...).
save :: [String] -> Maybe String -> FilePath -> MaxPat -> IO ()
save cmd layout dest mp = case cmd of
  [] -> ioError (userError "MaxGen.Lite.Py2Max.save: empty py2max command")
  exe : pre -> do
    writeMaxPat tmp mp
    callProcess exe (pre ++ ["optimize", tmp, "-o", dest] ++ maybe [] (\l -> ["--layout", l]) layout)
      `finally` removeFile tmp
  where
    tmp = dest ++ ".tmp.maxpat"
