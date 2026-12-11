{-# LANGUAGE AllowAmbiguousTypes #-}
{-# LANGUAGE GADTs #-}
{-# LANGUAGE TypeFamilies #-}
{-# LANGUAGE UndecidableInstances #-}

-- | Signal graphs as pure expressions, compiled to gen~ code or MSP boxes.
--
-- > voice f = S.tanh ((S.cycle f + S.cycle (f * 1.005)) * 0.4)
--
-- Equal expressions are one signal: the compiler merges structurally equal
-- subterms, so a reused expression becomes one box. Sources with no inputs
-- that differ per instance take a label: @noise "a"@ and @noise "b"@ are two
-- generators, while two uses of @noise "a"@ are one.
--
-- 'feedback' and 'feedbackN' close a loop through a one- or n-sample delay.
-- They set the 'Loop' index, and 'msp' accepts only 'NoLoop': MSP cannot run
-- a loop shorter than its signal vector, gen~ can. 'delay' without a loop
-- works in both.
module Hs2Max.Signal
  ( -- * Expressions
    Sig
  , Loop (..)
  , SigS
  , Mono
  , Stereo
  , cycle
  , phasor
  , noise
  , tanh
  , clip
  , biquad
  , slide
  , mtof
  , sqrt
  , min
  , max
  , gt
  , lt
  , eq
  , switch
  , delay
  , feedback
  , feedbackN
    -- * Backends
  , gen
  , msp
  , genCode
    -- * Graph
  , Term (..)
  , Op (..)
  , Graph (..)
  , GNode (..)
  , LoopVar (..)
  , compile
  , term
  , unsafeInput
  , rawGen
  , MkInputs
  ) where

import Data.Aeson ((.=))
import Data.Aeson.KeyMap qualified as KM
import Data.Kind (Type)
import Data.Map.Strict (Map)
import Data.Map.Strict qualified as M
import Data.Proxy (Proxy (..))
import Data.Text (Text)
import Data.Text qualified as T
import GHC.TypeLits (KnownSymbol, symbolVal)
import Hs2Max.Layout (boxWidthFor)
import Hs2Max.Lite.Expr (GNode (..), Graph (..), LoopVar (..), MspOps (..), Op (..), Term (..), app, compile, lowerGen, lowerMSP, mspBody, mspPorts, num, recTerm)
import Hs2Max.Lite.Expr qualified as E
import Hs2Max.Objects qualified as O
import Hs2Max.Patch (Patch, addBox, addLine, runPatch)
import Hs2Max.Typed (HL (..), InletRejects, Msg (..), Node, Signature (..), hlength, hmap, inletBox, outletBox, subpatcherBox, unsafeNode)
import Hs2Max.Types (BoxId)
import Prelude hiding (cycle, max, min, sqrt, tanh)
import Prelude qualified as P

-- | Whether an expression contains a feedback loop.
data Loop = NoLoop | Loop

-- | A signal expression. @k@ is always 'Signal'; it lets 'HL' hold signals.
type Sig :: Loop -> Msg -> Type
data Sig l k where
  Sig :: Term -> Sig l 'Signal

-- | Synonyms that spare call sites @DataKinds@: @SigS l@, @gen \@Mono@.
type SigS :: Loop -> Type
type SigS l = Sig l 'Signal

type Mono :: [Msg]
type Mono = '[ 'Signal]
type Stereo :: [Msg]
type Stereo = '[ 'Signal, 'Signal]

term :: Sig l k -> Term
term (Sig t) = t

-- | Input @k@ of the enclosing box, for simulation. Inside 'gen' or 'msp',
-- use the inputs the box passes in: an index past them adds an inlet the
-- box's type does not declare.
unsafeInput :: Int -> Sig l 'Signal
unsafeInput = Sig . Input

-- * Construction

un :: Op -> Sig l k -> Sig l k
un op (Sig a) = Sig (app op [a])

bin :: Op -> Sig l k -> Sig l k -> Sig l k
bin op (Sig a) (Sig b) = Sig (app op [a, b])

instance (k ~ 'Signal) => Num (Sig l k) where
  (+) = bin Add
  (-) = bin Sub
  (*) = bin Mul
  negate = bin Sub 0
  abs = un Abs
  signum = error "Hs2Max.Signal: signum has no MSP object"
  fromInteger = Sig . Const . fromInteger

instance (k ~ 'Signal) => Fractional (Sig l k) where
  (/) = bin Div
  fromRational = Sig . Const . fromRational

-- | Cosine oscillator at a frequency in Hz.
cycle :: Sig l 'Signal -> Sig l 'Signal
cycle = un Cycle

-- | 0..1 ramp at a frequency in Hz.
phasor :: Sig l 'Signal -> Sig l 'Signal
phasor = un Phasor

-- | White noise. The label tells generators apart.
noise :: Text -> Sig l 'Signal
noise label = Sig (app (Noise (T.unpack label)) [])

tanh, mtof, sqrt :: Sig l 'Signal -> Sig l 'Signal
tanh = un Tanh
mtof = un Mtof
sqrt = un Sqrt

min, max :: Sig l 'Signal -> Sig l 'Signal -> Sig l 'Signal
min = bin Min
max = bin Max

-- | Comparisons: 1 when true, else 0. @gt a b@ is @a > b@.
gt, lt, eq :: Sig l 'Signal -> Sig l 'Signal -> Sig l 'Signal
gt = bin Gt
lt = bin Lt
eq = bin Equal

-- | @switch c a b@ is @a@ where @c@ is not 0, else @b@. MSP runs it as
-- @selector~ 2@.
switch :: Sig l 'Signal -> Sig l 'Signal -> Sig l 'Signal -> Sig l 'Signal
switch (Sig c) (Sig a) (Sig b) = Sig (app Switch [c, a, b])

-- | @clip lo hi x@. When @lo > hi@ the result is @hi@, as in Max.
clip :: Sig l 'Signal -> Sig l 'Signal -> Sig l 'Signal -> Sig l 'Signal
clip (Sig lo) (Sig hi) (Sig x) = Sig (app Clip [x, lo, hi])

-- | @biquad a0 a1 a2 b1 b2 x@, as @biquad~@:
-- @y = a0*x + a1*x[-1] + a2*x[-2] - b1*y[-1] - b2*y[-2]@. No loop in the
-- type: MSP runs it as one object, gen as a History. Coefficients are
-- numbers: @biquad~@ reads a signal coefficient once per vector.
biquad :: Double -> Double -> Double -> Double -> Double -> Sig l 'Signal -> Sig l 'Signal
biquad a0 a1 a2 b1 b2 (Sig x) = Sig (app Biquad (x : map Const [a0, a1, a2, b1, b2]))

-- | @slide up down x@, as @slide~@: @y = y[-1] + (x - y[-1]) / s@, with
-- @s = up@ when @x@ rises and @down@ when it falls. Values below 1 act as 1.
slide :: Sig l 'Signal -> Sig l 'Signal -> Sig l 'Signal -> Sig l 'Signal
slide (Sig up) (Sig down) (Sig x) = Sig (app Slide [x, up, down])

-- | A one-sample feedback loop: @feedback (\\y -> x * 0.1 + y * 0.9)@ is a
-- one-pole lowpass. @y@ is the output one sample earlier, 0 at the start.
feedback :: (Sig 'Loop 'Signal -> Sig 'Loop 'Signal) -> Sig 'Loop 'Signal
feedback = feedbackN 1

-- | A loop through a @d@-sample delay: @y@ is the output @d@ samples earlier.
-- @feedbackN 100 (\\y -> x + y * 0.5)@ is a comb filter. @d@ must be at least 1.
feedbackN :: Int -> (Sig 'Loop 'Signal -> Sig 'Loop 'Signal) -> Sig 'Loop 'Signal
feedbackN d f
  | d < 1 = error ("Hs2Max.Signal.feedbackN: a loop needs a delay of at least 1, got " <> show d)
  | otherwise = Sig (recTerm d (term . f . Sig))

-- | The input @d@ samples earlier, 0 before that. No loop, so MSP can run it
-- (as @delay~@).
delay :: Int -> Sig l 'Signal -> Sig l 'Signal
delay d x
  | d < 0 = error ("Hs2Max.Signal.delay: negative delay " <> show d)
  | d == 0 = x
  | otherwise = un (Delay d) x

-- | GenExpr for a gen codebox, reading @in1..inN@ and writing @out1..@.
genCode :: Int -> Graph -> Text
genCode nIn = T.pack . E.genCode nIn

-- | Inputs @Input 1..n@ for the declared inlet kinds, all signals.
class MkInputs (ks :: [Msg]) where
  mkInputs :: Int -> HL (Sig l) ks

instance MkInputs '[] where
  mkInputs _ = HNil

instance (k ~ 'Signal, MkInputs ks) => MkInputs (k ': ks) where
  mkInputs i = Sig (Input i) :& mkInputs @ks (i + 1)

-- | A @gen.codebox~@ computing the outputs from the inputs. Loops allowed.
-- @gen \@Mono (\\(f :& HNil) -> S.cycle f * 0.2 :& HNil)@
gen ::
  forall ins outs l s.
  MkInputs ins =>
  (HL (Sig l) ins -> HL (Sig l) outs) -> Patch s (Node s "gen.codebox~" (InletRejects ins) outs)
gen f = do
  let ins = mkInputs @ins 1
      outs = lowerGen (hmap term (f ins))
  unsafeNode <$> rawGen (hlength ins) (length outs) (genCode (hlength ins) (compile outs))

-- | A @gen.codebox~@ with hand-written code and stated port counts; unchecked.
rawGen :: Int -> Int -> Text -> Patch s BoxId
rawGen nIn nOut code0 =
  addBox "gen.codebox~" (P.max 1 nIn) (P.max 1 nOut) (E.codeboxSize (T.unpack code)) Nothing
      ( KM.fromList
          [ "code" .= code
          , "fontname" .= ("<Monospaced>" :: Text)
          , "fontsize" .= (12.0 :: Double)
          , "outlettype" .= replicate (P.max 1 nOut) ("signal" :: Text)
          ]
      )
  where
    code = T.replace "\n" "\r\n" code0

-- * MSP

-- | A @[p name]@ subpatcher of MSP objects computing the outputs. Loops are
-- a type error: @Couldn't match type 'Loop with 'NoLoop@.
msp ::
  forall name ins outs s.
  (KnownSymbol name, MkInputs ins) =>
  (HL (Sig 'NoLoop) ins -> HL (Sig 'NoLoop) outs) -> Patch s (Node s name (InletRejects ins) outs)
msp f = do
  let ins = mkInputs @ins 1
      nIn = hlength ins
      outs = hmap term (f ins)
      nOut = length outs
      (inner, ()) = runPatch (mspBody mspOps nIn (compile (lowerMSP outs)))
  unsafeNode <$> subpatcherBox (T.pack (symbolVal (Proxy @name))) nIn nOut inner

mspOps :: MspOps (Patch t) BoxId
mspOps = MspOps inletBox outletBox (\name args -> mspBox (T.pack name) args) addLine

-- | An MSP box; port counts come from the generated signatures.
mspBox :: Text -> [Double] -> Patch t BoxId
mspBox name args =
  addBox "newobj" nIn nOut (boxWidthFor 12 (P.max nIn nOut) txt, 22) (Just txt) $
    KM.fromList ["outlettype" .= replicate nOut ("signal" :: Text)]
  where
    txt = T.unwords (name : map (T.pack . num) args)
    (nIn, nOut) = case (mspPorts (T.unpack name) args, M.lookup name portTable) of
      (Just ports, _) -> ports
      (_, Just sig) -> (length (sigIns sig), length (sigOuts sig))
      _ -> error ("Hs2Max.Signal: no signature for " <> T.unpack name)

portTable :: Map Text Signature
portTable = M.fromList [(sigName s, s) | s <- O.signatures]

