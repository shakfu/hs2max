-- expect: Cannot connect trigger outlet 1 (Bang) to cycle~ inlet 0: it rejects Bang
module Case where

import Hs2Max
import Hs2Max.Objects qualified as O

bad :: MaxPat
bad = build $ do
  t <- trigger (TInt :& TBang :& HNil)
  c <- O.cycle_ []
  out @1 t ~> c
