-- | The hs2max-lite binary (make hs2max-lite): the MicroHs compiler with
-- hs2max-lite embedded. It passes @-r@, so @hs2max-lite Patch.hs@ runs the
-- patch instead of silently writing @out.comb@, and @-q@, which hides the
-- warning that no @mhs.conf@ sits beside the binary.
module LiteMain (main) where

import Data.List (isSuffixOf)
import qualified MicroHs.Main as M
import System.Environment (getArgs, withArgs)
import System.FilePath (takeBaseName, takeDirectory)

main :: IO ()
main = getArgs >>= run . renameFlags

-- | A bare @-i@ means @--interactive@; MicroHs's bare @-i@, which clears the
-- module search path, is @--clear-search-path@. @-iPATH@ is unchanged.
renameFlags :: [String] -> [String]
renameFlags as = map rename opts ++ rest
  where
    (opts, rest) = break (== "--") as
    rename "-i" = "--interactive"
    rename "--clear-search-path" = "-i"
    rename a = a

run :: [String] -> IO ()
run as
  | any (`elem` ["-h", "-?", "--help"]) opts = putStr usage
  | "--mhs-help" `elem` opts = withArgs ["--help"] M.main
  | "--interactive" `elem` opts || all isFlag opts && not (any action opts) = do
      putStr banner
      mhs ("--interactive" : replImports ++ concatMap toModule as)
  | otherwise = mhs ("-r" : as)
  where
    opts = takeWhile (/= "--") as
    mhs xs = withArgs ("-q" : xs) M.main
    isFlag a = take 1 a == "-"
    -- Flags that do something other than start the REPL with no module.
    action a = a `elem` ["--version", "--numeric-version"] || take 2 a `elem` ["-e", "-L", "-P", "-Q"]

-- | MicroHs's REPL writes @import M@ for each module argument, so an
-- argument can carry @qualified ... as@.
replImports :: [String]
replImports = ["Hs2Max.Lite", "qualified Hs2Max.Lite.Objects as O", "qualified Hs2Max.Lite.Signal as S", "qualified Hs2Max.Lite.Dsp as D"]

-- | The REPL imports modules, not files: @dir/Synth.hs@ becomes @-idir Synth@.
-- A bare @-i@ would clear the search path, so an empty directory adds none.
toModule :: String -> [String]
toModule a
  | ".hs" `isSuffixOf` a && take 1 a /= "-" = ["-i" ++ d | let d = takeDirectory a, d `notElem` ["", "."]] ++ [takeBaseName a]
  | otherwise = [a]

banner :: String
banner =
  unlines
    [ "hs2max-lite REPL. Imported: Hs2Max.Lite, Hs2Max.Lite.Objects as O, Hs2Max.Lite.Signal as S,"
    , "Hs2Max.Lite.Dsp as D."
    , "  writePatch \"x.maxpat\" p   write patch p"
    , "  :reload                    reload modules after editing them"
    , "  :help, :quit"
    ]

usage :: String
usage =
  unlines
    [ "Usage:"
    , "  hs2max-lite FILE.hs [-- ARGS]                compile FILE.hs and run its main"
    , "  hs2max-lite [-i|--interactive] [FILE.hs]     REPL with hs2max-lite imported, and FILE.hs if given"
    , "  hs2max-lite -h | --help                      this text"
    , "  hs2max-lite --mhs-help                       MicroHs options, also accepted here, except:"
    , "    -i                    is --interactive"
    , "    --clear-search-path   is MicroHs's -i: clear the module search path"
    , ""
    , "hs2max-lite is the MicroHs compiler with its base library and the"
    , "hs2max-lite library built in. FILE.hs's main writes the .maxpat:"
    , ""
    , "  main = writePatch \"synth.maxpat\" synth"
    ]
