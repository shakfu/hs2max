-- expect: Couldn't match type: '[]
module Case where

import Hs2Max
import Hs2Max.Objects qualified as O

bad :: MaxPat
bad = build $ do
  _ <- trigger HNil
  pure ()
