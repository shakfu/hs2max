-- expect: Cannot connect flonum outlet 0 (MFloat) to fx inlet 0: it rejects MFloat
module Case where

import Hs2Max
import Hs2Max.Objects qualified as O

bad :: MaxPat
bad = build $ do
  f <- O.flonum []
  fx <- subpatcher @"fx" @'[ 'MInt] $ \(i :& HNil) -> do
    p <- O.print []
    i ~> p
    pure HNil
  f ~> fx
