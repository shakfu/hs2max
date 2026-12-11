-- expect: Cannot connect metro outlet 0 (Bang) to cycle~ inlet 0: it rejects Bang
module Case where

import Hs2Max
import Hs2Max.Objects qualified as O

bad :: MaxPat
bad = build $ do
  m <- O.metro [500]
  c <- O.cycle_ []
  m ~> c
