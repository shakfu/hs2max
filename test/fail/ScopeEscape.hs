-- expect: rigid type variable
module Case where

import MaxGen
import MaxGen.Objects qualified as O

bad :: MaxPat
bad = build $ do
  outer <- O.cycle_ []
  _ <- subpatcher @"fx" @'[ 'Signal] $ \(i :& HNil) -> do
    g <- O.times_ [0.5]
    i ~> g
    pure (Export outer :& HNil)
  pure ()
