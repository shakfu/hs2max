-- expect: Expected: Sig NoLoop Signal
module Case where

import MaxGen

bad :: MaxPat
bad = build $ do
  _ <- msp @"lp" @'[ 'Signal] $ \(x :& HNil) -> feedback (\y -> x * 0.1 + y * 0.9) :& HNil
  pure ()
