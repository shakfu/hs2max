-- expect: Couldn't match type: '[]
module Case where

import MaxGen
import MaxGen.Objects qualified as O

bad :: MaxPat
bad = build $ do
  _ <- trigger HNil
  pure ()
