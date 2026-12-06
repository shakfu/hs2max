-- | Hand a built patch to the py2max CLI for layout, validation, SVG and
-- .amxd output.
--
-- The .maxpat file is the interface: maxgen writes it, py2max reads it.
module MaxGen.Py2Max
  ( Py2Max (..)
  , Py2MaxError (..)
  , py2maxFromEnv
  , splitCommand
  , save
  , optimize
  , validate
  , preview
  ) where

import Control.Exception (Exception, bracket, throwIO)
import Data.Char (isSpace)
import MaxGen.Patch (savePatch)
import MaxGen.Types (MaxPat)
import System.Directory (getTemporaryDirectory, removeFile)
import System.Environment (lookupEnv)
import System.Exit (ExitCode (..))
import System.IO (hClose, openTempFile)
import System.Process (readProcessWithExitCode)

-- | How to run py2max, e.g. @["py2max"]@ or
-- @["uv", "run", "--project", "../py2max", "py2max"]@.
newtype Py2Max = Py2Max {py2maxCmd :: [String]}
  deriving (Eq, Show)

data Py2MaxError = Py2MaxError {errArgs :: [String], errCode :: Int, errOutput :: String}
  deriving (Show)

instance Exception Py2MaxError

-- | @MAXGEN_PY2MAX@, split on spaces outside quotes, else @py2max@ on the
-- PATH: @uv run --project "\/my dir\/py2max" py2max@.
py2maxFromEnv :: IO Py2Max
py2maxFromEnv = Py2Max . maybe ["py2max"] splitCommand <$> lookupEnv "MAXGEN_PY2MAX"

-- | Split on whitespace; single or double quotes group a word.
splitCommand :: String -> [String]
splitCommand = go
  where
    go s = case dropWhile isSpace s of
      "" -> []
      s' -> let (w, rest) = word s' in w : go rest
    word = \case
      c : cs | c `elem` ("'\"" :: String) ->
        let (q, rest) = break (== c) cs
            (w, rest') = word (drop 1 rest)
         in (q <> w, rest')
      c : cs | not (isSpace c) -> let (w, rest) = word cs in (c : w, rest)
      cs -> ("", cs)

run :: Py2Max -> [String] -> IO (ExitCode, String)
run (Py2Max cmd) args = case cmd of
  [] -> throwIO (Py2MaxError args 127 "empty py2max command")
  (exe : pre) -> do
    (code, o, e) <- readProcessWithExitCode exe (pre <> args) ""
    pure (code, o <> e)

runOk :: Py2Max -> [String] -> IO ()
runOk py args =
  run py args >>= \case
    (ExitSuccess, _) -> pure ()
    (ExitFailure c, o) -> throwIO (Py2MaxError args c o)

-- | Lay out a patch with py2max and write it to @dest@. A @.amxd@ @dest@
-- gives a Max for Live device. @layout@ names a py2max layout manager
-- (@topdown@, @grid@, @flow@, ...); 'Nothing' uses py2max's default.
save :: Py2Max -> Maybe String -> FilePath -> MaxPat -> IO ()
save py layout dest mp = withTempMaxpat mp $ \tmp -> optimize py layout tmp dest

-- | Run @py2max optimize@ on a file.
optimize :: Py2Max -> Maybe String -> FilePath -> FilePath -> IO ()
optimize py layout src dest =
  runOk py (["optimize", src, "-o", dest] <> maybe [] (\l -> ["--layout", l]) layout)

-- | Run @py2max validate@: 'Right' when clean, else 'Left' with its findings.
validate :: Py2Max -> FilePath -> IO (Either String String)
validate py path =
  run py ["validate", path] >>= \case
    (ExitSuccess, o) -> pure (Right o)
    (ExitFailure 1, o) -> pure (Left o)
    (ExitFailure c, o) -> throwIO (Py2MaxError ["validate", path] c o)

-- | Write an SVG rendering of a patch file.
preview :: Py2Max -> FilePath -> FilePath -> IO ()
preview py src svg = runOk py ["preview", src, "-o", svg]

withTempMaxpat :: MaxPat -> (FilePath -> IO a) -> IO a
withTempMaxpat mp act = do
  dir <- getTemporaryDirectory
  bracket
    (openTempFile dir "maxgen.maxpat")
    (\(p, _) -> removeFile p)
    (\(p, h) -> hClose h >> savePatch p mp >> act p)
