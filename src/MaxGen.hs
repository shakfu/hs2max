-- | Typed Max/MSP patch generation on top of py2max.
--
-- Object constructors live in "MaxGen.Objects" and signal operators in
-- "MaxGen.Signal"; import both qualified.
module MaxGen
  ( module MaxGen.Typed
  , module MaxGen.Variadic
  , module MaxGen.Types
  , Sig
  , Loop (..)
  , gen
  , msp
  , feedback
  , savePatch
  , loadPatch
  ) where

import MaxGen.Patch (loadPatch, savePatch)
import MaxGen.Signal (Loop (..), Sig, feedback, gen, msp)
import MaxGen.Typed hiding (atomText, hlength, hmap, unsafeNode)
import MaxGen.Types
import MaxGen.Variadic
