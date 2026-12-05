-- expect: ezdac~ has no outlet 0 (it has 0)
module Case where

import MaxGen
import MaxGen.Objects qualified as O

bad :: MaxPat
bad = build $ do
  d <- O.ezdac_ []
  p <- O.print []
  d ~> p
