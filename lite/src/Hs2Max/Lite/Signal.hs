-- | Signal expressions compiled to gen~ code or MSP boxes, as in
-- "Hs2Max.Signal", without type-level loop tracking.
--
-- > voice f = S.tanh ((S.cycle f + S.cycle (f * 1.005)) * 0.4)
--
-- Equal expressions are one signal: a reused expression becomes one box.
-- @noise "a"@ and @noise "b"@ are two generators; two uses of @noise "a"@
-- are one. A loop in 'msp', @feedbackN 0@, a negative 'delay' and 'signum'
-- are reported by 'Hs2Max.Lite.build', as is an infinite or NaN constant.
module Hs2Max.Lite.Signal
  ( Sig
  , cycle
  , phasor
  , noise
  , tanh
  , clip
  , biquad
  , slide
  , mtof
  , sqrt
  , floor
  , samplerate
  , min
  , max
  , gt
  , lt
  , eq
  , switch
  , delay
  , feedback
  , feedbackN
  , feedbacks
  , gen
  , msp
  , rawGen
  ) where

import Data.List (nub, union)
import Hs2Max.Lite.Core
import qualified Hs2Max.Lite.Dsp as D
import Hs2Max.Lite.Expr
import Hs2Max.Lite.Json (Json (..))
import qualified Hs2Max.Lite.Objects as O
import Prelude hiding (cycle, floor, max, min, sqrt, tanh)
import qualified Prelude as P

-- | A signal expression, with the errors found while building it.
data Sig = Sig [String] Term

un :: Op -> Sig -> Sig
un op (Sig e a) = Sig e (app op [a])

bin :: Op -> Sig -> Sig -> Sig
-- Errors merge without repeats: a value used twice would double its list.
bin op (Sig e a) (Sig f b) = Sig (e `union` f) (app op [a, b])

bad :: String -> Sig
bad msg = Sig [msg] (Const 0)

constant :: Double -> Sig
constant = maybe (bad notFinite) (Sig [] . Const) . finite

instance Num Sig where
  (+) = bin Add
  (-) = bin Sub
  (*) = bin Mul
  negate = bin Sub 0
  abs = un Abs
  signum _ = bad "signum has no MSP object"
  fromInteger = constant . fromInteger

instance Fractional Sig where
  (/) = bin Div
  fromRational = constant . fromRational

-- | The elementary functions, so Prelude's @exp@, @pi@ and @**@ work on
-- signals. @log@ of a value below 1e-30 is @log 1e-30@, and @**@ gives 0
-- where the result is infinite or undefined. The inverse functions are
-- reported by 'Hs2Max.Lite.build'.
instance Floating (Sig) where
  pi = constant pi
  exp = un Exp
  log x = un Log (max x 1e-30)
  sin = un Sin
  cos = un Cos
  tan = un Tan
  tanh = un Tanh
  sqrt = un Sqrt
  (**) = bin Pow
  sinh x = (exp x - exp (negate x)) / 2
  cosh x = (exp x + exp (negate x)) / 2
  asin _ = unsupported "asin"
  acos _ = unsupported "acos"
  atan _ = unsupported "atan"
  asinh _ = unsupported "asinh"
  acosh _ = unsupported "acosh"
  atanh _ = unsupported "atanh"

unsupported :: String -> Sig
unsupported name = bad (name ++ " of a signal is not supported")

instance D.Dsp Sig where
  phasor = phasor
  samplerate = samplerate
  floor = floor
  delay = delay
  min = min
  max = max
  gt = gt
  lt = lt
  switch = switch
  slide = slide
  biquad = biquad

instance D.DspLoop Sig where
  feedback = feedback
  feedbacks = feedbacks

-- | Cosine oscillator at a frequency in Hz.
cycle :: Sig -> Sig
cycle = un Cycle

-- | 0..1 ramp at a frequency in Hz.
phasor :: Sig -> Sig
phasor = un Phasor

-- | White noise. The label tells generators apart.
noise :: String -> Sig
noise label = Sig [] (app (Noise label) [])

tanh, mtof, sqrt :: Sig -> Sig
tanh = un Tanh
mtof = un Mtof
sqrt = un Sqrt

min, max :: Sig -> Sig -> Sig
min = bin Min
max = bin Max

-- | The largest whole number not above the input.
floor :: Sig -> Sig
floor = un Floor

-- | The sample rate in Hz, known when the patch runs.
samplerate :: Sig
samplerate = Sig [] (app SampleRate [])

-- | Comparisons: 1 when true, else 0. @gt a b@ is @a > b@.
gt, lt, eq :: Sig -> Sig -> Sig
gt = bin Gt
lt = bin Lt
eq = bin Equal

-- | @switch c a b@ is @a@ where @c@ is not 0, else @b@. MSP runs it as
-- @selector~ 2@.
switch :: Sig -> Sig -> Sig -> Sig
switch (Sig e c) (Sig f a) (Sig g b) = Sig (e `union` f `union` g) (app Switch [c, a, b])

-- | @clip lo hi x@. When @lo > hi@ the result is @hi@, as in Max.
clip :: Sig -> Sig -> Sig -> Sig
clip (Sig e lo) (Sig f hi) (Sig g x) = Sig (e `union` f `union` g) (app Clip [x, lo, hi])

-- | @biquad a0 a1 a2 b1 b2 x@, as @biquad~@:
-- @y = a0*x + a1*x[-1] + a2*x[-2] - b1*y[-1] - b2*y[-2]@. MSP runs it as
-- one object, gen as a loop.
biquad :: Double -> Double -> Double -> Double -> Double -> Sig -> Sig
biquad a0 a1 a2 b1 b2 (Sig e x) = Sig (e `union` f) (app Biquad (x : cs))
  where (f, cs) = maybe ([notFinite], map Const [0, 0, 0, 0, 0]) (\as -> ([], map Const as)) (mapM finite [a0, a1, a2, b1, b2])

-- | @slide up down x@, as @slide~@: @y = y[-1] + (x - y[-1]) / s@, with
-- @s = up@ when @x@ rises and @down@ when it falls. Values below 1 act as 1.
slide :: Sig -> Sig -> Sig -> Sig
slide (Sig e up) (Sig f down) (Sig g x) = Sig (e `union` f `union` g) (app Slide [x, up, down])

-- | A one-sample feedback loop: @feedback (\\y -> x * 0.1 + y * 0.9)@ is a
-- one-pole lowpass. @y@ is the output one sample earlier, 0 at the start.
-- gen only.
feedback :: (Sig -> Sig) -> Sig
feedback = feedbackN 1

-- | A loop through a @d@-sample delay, @d >= 1@: @y@ is the output @d@
-- samples earlier. @feedbackN 100 (\\y -> x + y * 0.5)@ is a comb filter.
feedbackN :: Int -> (Sig -> Sig) -> Sig
feedbackN d f
  | d < 1 = bad ("feedbackN: a loop needs a delay of at least 1, got " ++ show d)
  | otherwise = head (feedbacks [d] (\ys -> let y = f (head ys) in ([y], [y])))

-- | Loops that read each other, for filters and oscillators with more than
-- one state. @feedbacks ds f@ makes one loop per delay in @ds@, in samples.
-- @f@ gets each loop's delayed value, and returns their next values and the
-- results. A sine and cosine that turn by @w@ radians per sample:
--
-- > feedbacks [1, 1] (\\[s, c] -> let { s' = s + w * c; c' = c - w * s' } in ([s', c'], [s']))
feedbacks :: [Int] -> ([Sig] -> ([Sig], [Sig])) -> [Sig]
feedbacks ds f
  | length nexts /= length ds = [bad ("feedbacks: " ++ show (length ds) ++ " delays but " ++ show (length nexts) ++ " next values")]
  | any (< 1) ds = [bad ("feedbacks: a loop needs a delay of at least 1, got " ++ show (minimum ds))]
  | otherwise = map (Sig errs) (recTerms ds (\hs -> let (a, b) = f (map (Sig []) hs) in (map termOf a, map termOf b)))
  where
    termOf (Sig _ t) = t
    (nexts, outs) = f (map (const (Sig [] (Const 0))) ds)
    errs = foldr (\(Sig e _) acc -> e `union` acc) [] (nexts ++ outs)

-- | The input @d@ samples earlier, 0 before that. MSP runs it as @delay~@.
delay :: Int -> Sig -> Sig
delay d x@(Sig e t)
  | d < 0 = bad ("delay: negative delay " ++ show d)
  | d == 0 = x
  | otherwise = Sig e (app (Delay d) [t])

-- | A @gen.codebox~@ with @n@ signal inputs computing the outputs. Loops
-- allowed: @gen 1 (\\[f] -> [S.cycle f * 0.2])@.
gen :: Int -> ([Sig] -> [Sig]) -> Patch s (Node s)
gen nIn f = do
  let outs = f (inputs nIn)
      terms = lowerGen [t | Sig _ t <- outs]
  reportAll "gen~" outs
  b <- codebox nIn (length outs) (genCode nIn (compile terms))
  pure (mkNode b (Spec "gen.codebox~" (replicate nIn [Bang, MList]) (replicate (length outs) Signal)))

-- | A @[p name]@ subpatcher of MSP objects with @n@ signal inputs. A
-- 'feedback' loop is an error: MSP cannot loop within a signal vector.
msp :: String -> Int -> ([Sig] -> [Sig]) -> Patch s (Node s)
msp name nIn f = do
  let outs = f (inputs nIn)
      terms = [t | Sig _ t <- outs]
      looped = any hasLoop terms
      (_, inner) = runPatch (if looped then pure () else mspBody ops nIn (compile (lowerMSP terms)))
  reportAll ("msp " ++ name) outs
  if looped then addError ("msp " ++ name ++ ": feedback needs gen; MSP cannot loop within a signal vector") else pure ()
  subpatcherBox (Spec name (replicate nIn [Bang, MList]) (replicate (length outs) Signal)) inner
  where
    ops = MspOps inletBox outletBox mspBox addLine

-- | A @gen.codebox~@ with hand-written code and stated port counts; unchecked.
rawGen :: Int -> Int -> String -> Patch s (Node s)
rawGen nIn nOut code = do
  b <- codebox nIn nOut code
  pure (mkNode b (Spec "gen.codebox~" (replicate nIn []) (replicate nOut Signal)))

inputs :: Int -> [Sig]
inputs n = [Sig [] (Input i) | i <- [1 .. n]]

reportAll :: String -> [Sig] -> Patch s ()
reportAll what outs = mapM_ (\e -> addError (what ++ ": " ++ e)) (nub (concat [e | Sig e _ <- outs]))

codebox :: Int -> Int -> String -> Patch s Int
codebox nIn nOut code0 =
  addBox "gen.codebox~" (P.max 1 nIn) (P.max 1 nOut) (codeboxSize code) Nothing
    [ ("code", JStr code)
    , ("fontname", JStr "<Monospaced>")
    , ("fontsize", JNum 12)
    , ("outlettype", strs (replicate (P.max 1 nOut) "signal"))
    ]
  where
    code = crlf code0

-- | An MSP box; port counts come from the generated objects.
mspBox :: String -> [Double] -> Patch t Int
mspBox name args =
  addBox "newobj" nIn nOut (boxWidthFor 12 (P.max nIn nOut) txt, 22) (Just txt) [("outlettype", strs (replicate nOut "signal"))]
  where
    txt = unwords (name : map num args)
    (nIn, nOut) = case (mspPorts name args, [s | s <- O.specs, specName s == name]) of
      (Just ports, _) -> ports
      (_, s : _) -> (length (specIns s), length (specOuts s))
      _ -> error ("Hs2Max.Lite.Signal: no object " ++ name)
