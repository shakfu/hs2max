-- expect: Cannot connect metro outlet 0 (Bang) to fx inlet 0: it rejects Bang
module Case where

import Hs2Max
import Hs2Max.Objects qualified as O

bad :: MaxPat
bad = build $ do
  m <- O.metro [500]
  fx <- subpatcher @"fx" @'[ 'Signal] $ \(i :& HNil) -> do
    g <- O.times_ [0.5]
    i ~> g
    pure (Export g :& HNil)
  m ~> fx
