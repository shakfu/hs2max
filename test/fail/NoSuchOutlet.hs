-- expect: metro has no outlet 1 (it has 1)
module Case where

import MaxGen
import MaxGen.Objects qualified as O

bad :: MaxPat
bad = build $ do
  m <- O.metro [500]
  p <- O.print []
  out @1 m ~> p
