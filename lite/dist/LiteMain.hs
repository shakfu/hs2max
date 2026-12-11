-- | The hs2max-lite binary (make dist-lite): the MicroHs compiler with
-- hs2max-lite embedded, quiet by default. @-q@ hides the warning that no
-- @mhs.conf@ sits beside the binary; compile errors still print.
module LiteMain (main) where

import qualified MicroHs.Main as M
import System.Environment (getArgs, withArgs)

main :: IO ()
main = getArgs >>= \as -> withArgs ("-q" : as) M.main
