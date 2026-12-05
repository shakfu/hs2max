-- expect: No instance for
module Case where

import MaxGen
import MaxGen.Objects qualified as O

bad :: MaxPat
bad = build $ do
  _ <- O.toggle [1]
  pure ()
