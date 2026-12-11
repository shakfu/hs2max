-- expect: ezdac~ has no outlet 0 (it has 0)
module Case where

import Hs2Max
import Hs2Max.Objects qualified as O

bad :: MaxPat
bad = build $ do
  d <- O.ezdac_ []
  p <- O.print []
  d ~> p
