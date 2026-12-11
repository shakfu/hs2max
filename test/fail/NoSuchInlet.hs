-- expect: dac~ has no inlet 2 (it has 2)
module Case where

import Hs2Max
import Hs2Max.Objects qualified as O

bad :: MaxPat
bad = build $ do
  c <- O.cycle_ []
  d <- dac (Ch 1 :& Ch 2 :& HNil)
  c ~> inl @2 d
