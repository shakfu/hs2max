-- | Typed Max/MSP patch generation on top of py2max.
--
-- Object constructors live in "Hs2Max.Objects" and signal operators in
-- "Hs2Max.Signal"; import both qualified.
module Hs2Max
  ( module Hs2Max.Typed
  , module Hs2Max.Variadic
  , module Hs2Max.Types
  , Sig
  , Loop (..)
  , SigS
  , Mono
  , Stereo
  , gen
  , msp
  , feedback
  , savePatch
  , loadPatch
  ) where

import Hs2Max.Patch (loadPatch, savePatch)
import Hs2Max.Signal (Loop (..), Mono, Sig, SigS, Stereo, feedback, gen, msp)
import Hs2Max.Typed hiding (atomText, hlength, hmap, inletBox, newObj, outletBox, subpatcherBox, unsafeNode)
import Hs2Max.Types
import Hs2Max.Variadic
