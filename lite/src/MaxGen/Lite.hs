-- | maxgen with the port model in values instead of types. It compiles
-- under MicroHs and GHC, using only @base@ and 'RankNTypes'.
--
-- '~>' checks each cord as it is added; 'build' returns every bad cord.
-- The scope parameter @s@ still makes a box from another patcher a
-- compile error, as in 'Control.Monad.ST.ST'.
--
-- Object constructors live in "MaxGen.Lite.Objects" and signal operators
-- in "MaxGen.Lite.Signal"; import both qualified.
module MaxGen.Lite
  ( -- * Ports
    Msg (..)
  , Spec (..)
  , Node
  , nodeSpec
  , Out
  , In
  , out
  , inl
  , Source
  , Sink
  , (~>)
  , (>-)
    -- * Building
  , Patch
  , MaxPat (..)
  , build
  , writeMaxPat
  , Atom (..)
  , Attr
  , obj
  , ui
  , message
  , comment
  , raw
  , props
  , subpatcher
  , specOf
    -- * Objects whose ports follow their arguments
  , Trig (..)
  , trigger
  , pack
  , unpack
  , route
  , select
  , gate
  , dac
  , adc
    -- * Signal expressions
  , Sig
  , gen
  , msp
  , feedback
  ) where

import MaxGen.Lite.Core
import MaxGen.Lite.Signal (Sig, feedback, gen, msp)
