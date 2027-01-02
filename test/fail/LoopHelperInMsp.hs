-- expect: Couldn't match type
module Case where

import Hs2Max
import Hs2Max.Dsp qualified as D

bad :: MaxPat
bad = build $ do
  _ <- msp @"sh" @'[ 'Signal, 'Signal] $ \(t :& x :& HNil) -> D.hold t x :& HNil
  pure ()
