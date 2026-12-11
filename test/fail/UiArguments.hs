-- expect: No instance for
module Case where

import Hs2Max
import Hs2Max.Objects qualified as O

bad :: MaxPat
bad = build $ do
  _ <- O.toggle [1]
  pure ()
