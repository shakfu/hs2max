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
module MaxGen.Signal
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

import Control.Monad (forM, forM_, replicateM, zipWithM_)
import Control.Monad.State.Strict (State, gets, modify', runState)
import Data.Aeson ((.=))
import Data.Aeson.KeyMap qualified as KM
import Data.Kind (Type)
import Data.Map.Strict (Map)
import Data.Map.Strict qualified as M
import Data.Maybe (fromMaybe)
import Data.Proxy (Proxy (..))
import Data.Text (Text)
import Data.Text qualified as T
import GHC.TypeLits (KnownSymbol, symbolVal)
import MaxGen.Layout (boxWidthFor)
import MaxGen.Objects qualified as O
import MaxGen.Patch (Patch, addBox, addLine, runPatch)
import MaxGen.Typed (Atom (..), HL (..), InletRejects, Msg (..), Node, Signature (..), atomText, hlength, hmap, inletBox, outletBox, subpatcherBox, unsafeNode)
import MaxGen.Types (BoxId)
import Prelude hiding (cycle, max, min, sqrt, tanh)
import Prelude qualified as P

-- | Whether an expression contains a feedback loop.
data Loop = NoLoop | Loop

data Op = Add | Sub | Mul | Div | Min | Max | Cycle | Phasor | Noise Text | Tanh | Clip | Mtof | Abs | Sqrt | Delay Int | Biquad | Slide
  | Gt | Switch -- ^ gen only: from 'lowerGen'
  deriving (Eq, Ord, Show)

-- | The expression tree. @Hist n@ reads the delayed value of the enclosing
-- @Rec n d@, @d@ samples late; nested loops get distinct @n@.
data Term = Const Double | Input Int | App Op [Term] | Hist Int | Rec Int Int Term
  deriving (Eq, Ord, Show)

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

-- | 'App', folded when every argument is constant, the op is pure and the
-- result is finite: neither backend can write @Infinity@ or @NaN@ as a number.
app :: Op -> [Term] -> Term
app op ts = maybe (App op ts) Const (traverse constOf ts >>= fold op >>= finite)
  where
    finite c = if isNaN c || isInfinite c then Nothing else Just c
    constOf = \case
      Const c -> Just c
      _ -> Nothing

fold :: Op -> [Double] -> Maybe Double
fold op cs = case (op, cs) of
  (Add, [a, b]) -> Just (a + b)
  (Sub, [a, b]) -> Just (a - b)
  (Mul, [a, b]) -> Just (a * b)
  (Div, [a, b]) | b /= 0 -> Just (a / b)
  (Min, [a, b]) -> Just (P.min a b)
  (Max, [a, b]) -> Just (P.max a b)
  (Tanh, [a]) -> Just (P.tanh a)
  (Clip, [x, lo, hi]) -> Just (P.min hi (P.max lo x)) -- Max gives hi when lo > hi
  (Mtof, [m]) -> Just (440 * 2 ** ((m - 69) / 12))
  (Abs, [a]) -> Just (P.abs a)
  (Sqrt, [a]) | a >= 0 -> Just (P.sqrt a)
  (Gt, [a, b]) -> Just (if a > b then 1 else 0)
  (Switch, [c, a, b]) -> Just (if c /= 0 then a else b)
  _ -> Nothing -- oscillators, noise, division by zero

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
  signum = error "MaxGen.Signal: signum has no MSP object"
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
noise label = Sig (App (Noise label) [])

tanh, mtof, sqrt :: Sig l 'Signal -> Sig l 'Signal
tanh = un Tanh
mtof = un Mtof
sqrt = un Sqrt

min, max :: Sig l 'Signal -> Sig l 'Signal -> Sig l 'Signal
min = bin Min
max = bin Max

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
  | d < 1 = error ("MaxGen.Signal.feedbackN: a loop needs a delay of at least 1, got " <> show d)
  | otherwise = Sig (Rec n d body)
  where
    -- Circular: n is one above every loop inside body, and finding those
    -- never reads Hist n (Axelsson and Claessen, "Using circular programs
    -- for higher-order syntax", ICFP 2013).
    body = term (f (Sig (Hist n)))
    n = 1 + maxBound' body
    maxBound' = \case
      Rec m _ _ -> m
      App _ ts -> maximum (0 : map maxBound' ts)
      _ -> 0

-- | The input @d@ samples earlier, 0 before that. No loop, so MSP can run it
-- (as @delay~@).
delay :: Int -> Sig l 'Signal -> Sig l 'Signal
delay d x
  | d < 0 = error ("MaxGen.Signal.delay: negative delay " <> show d)
  | d == 0 = x
  | otherwise = un (Delay d) x

-- * Graph

data GNode = GConst Double | GInput Int | GApp Op [Int] | GHist Int
  deriving (Eq, Ord, Show)

-- | A loop variable: id, delay in samples, and the node whose value it delays.
data LoopVar = LoopVar {lvId :: Int, lvDelay :: Int, lvValue :: Int}
  deriving (Eq, Show)

-- | A shared graph: nodes in dependency order, loop variables, and the
-- output nodes.
data Graph = Graph {gNodes :: [(Int, GNode)], gLoops :: [LoopVar], gOuts :: [Int]}
  deriving (Eq, Show)

data CS = CS
  { csNodes :: Map GNode Int
  , csRecs :: Map (Map Int Int, Term) Int
  , csOrder :: [(Int, GNode)] -- newest first
  , csLoops :: [LoopVar]
  , csNextLoop :: Int
  }

-- | Merge equal subterms and name loop variables. Time is linear in the
-- expanded tree, so a term reused many levels deep is walked once per use.
compile :: [Term] -> Graph
compile roots = Graph (reverse (csOrder st)) (reverse (csLoops st)) outs
  where
    (outs, st) = runState (mapM (go M.empty) roots) (CS M.empty M.empty [] [] 1)
    go :: Map Int Int -> Term -> State CS Int
    go env = \case
      Const c -> intern (GConst c)
      Input i -> intern (GInput i)
      Hist n -> intern (GHist (env M.! n))
      App op ts -> mapM (go env) ts >>= intern . GApp op
      t@(Rec n d body) ->
        gets (M.lookup (env, t) . csRecs) >>= \case
          Just i -> pure i
          Nothing -> do
            h <- gets csNextLoop
            modify' (\s -> s {csNextLoop = h + 1})
            v <- go (M.insert n h env) body
            modify' (\s -> s {csRecs = M.insert (env, t) v (csRecs s), csLoops = LoopVar h d v : csLoops s})
            pure v
    intern g =
      gets (M.lookup g . csNodes) >>= \case
        Just i -> pure i
        Nothing -> do
          i <- gets (M.size . csNodes)
          modify' (\s -> s {csNodes = M.insert g i (csNodes s), csOrder = (i, g) : csOrder s})
          pure i

-- * gen~

-- | GenExpr for a gen codebox, reading @in1..inN@ and writing @out1..@.
genCode :: Int -> Graph -> Text
genCode nIn (Graph nodes loops outs) =
  T.unlines $
    [loopDecl lv | lv <- loops]
      <> ["Delay d" <> tshow i <> "(" <> tshow (n + 1) <> ");" | (i, GApp (Delay n) _) <- nodes]
      <> concat [stmt i g | (i, g@(GApp _ _)) <- nodes]
      <> [loopWrite lv | lv <- loops]
      <> ["out" <> tshow k <> " = " <> ref v <> ";" | (k, v) <- zip [1 :: Int ..] outs]
      -- an inlet's count comes from the code, so name every input
      <> ["unused_in" <> tshow k <> " = in" <> tshow k <> ";" | k <- [1 .. nIn], k `notElem` used]
  where
    table = M.fromList nodes
    loopTable = M.fromList [(lvId lv, lv) | lv <- loops]
    used = [k | (_, GInput k) <- nodes]
    -- a one-sample loop is a History; a longer one a Delay read before write
    -- the documented form; initial value 0 is the default
    loopDecl (LoopVar h 1 _) = "History h" <> tshow h <> ";"
    loopDecl (LoopVar h d _) = "Delay h" <> tshow h <> "(" <> tshow (d + 1) <> ");"
    loopWrite (LoopVar h 1 v) = "h" <> tshow h <> " = " <> ref v <> ";"
    loopWrite (LoopVar h _ v) = "h" <> tshow h <> ".write(" <> ref v <> ");"
    stmt i = \case
      GApp (Delay n) [x] ->
        ["d" <> tshow i <> ".write(" <> ref x <> ");", var i <> " = d" <> tshow i <> ".read(" <> tshow n <> ");"]
      g -> [var i <> " = " <> rhs g <> ";"]
    var i = "v" <> tshow i
    ref i = case table M.! i of
      GConst c -> num c
      GInput k -> "in" <> tshow k
      GHist h -> case lvDelay (loopTable M.! h) of
        1 -> "h" <> tshow h
        d -> "h" <> tshow h <> ".read(" <> tshow d <> ")"
      GApp _ _ -> var i
    rhs = \case
      GApp op args -> case (op, map ref args) of
        (Add, [a, b]) -> a <> " + " <> b
        (Sub, [a, b]) -> a <> " - " <> b
        (Mul, [a, b]) -> a <> " * " <> b
        (Div, [a, b]) -> a <> " / " <> b
        (Noise _, []) -> "noise()"
        (_, as) -> genName op <> "(" <> T.intercalate ", " as <> ")"
      g -> error ("MaxGen.Signal.genCode: not an op: " <> show g)

genName :: Op -> Text
genName = \case
  Min -> "min"
  Max -> "max"
  Cycle -> "cycle"
  Phasor -> "phasor"
  Tanh -> "tanh"
  Clip -> "clip"
  Mtof -> "mtof"
  Abs -> "abs"
  Sqrt -> "sqrt"
  Gt -> "gt"
  Switch -> "switch"
  op -> error ("MaxGen.Signal.genName: no gen function for " <> show op)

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
      outs = map lowerGen (hmap term (f ins))
  unsafeNode <$> rawGen (hlength ins) (length outs) (genCode (hlength ins) (compile outs))

-- | Rewrite operations whose gen operator differs from MSP (measured by
-- @make probe@): gen @phasor@ runs a sample ahead of @phasor~@, and gen
-- @sqrt@ of a negative is NaN where @sqrt~@ gives 0. Expand @biquad@ and
-- @slide@, which have no single gen operator, into loops.
lowerGen :: Term -> Term
lowerGen = \case
  App Phasor [f] -> App (Delay 1) [App Phasor [lowerGen f]]
  App Sqrt [x] -> App Sqrt [App Max [lowerGen x, Const 0]]
  App Biquad ts -> biquadLoop (map lowerGen ts)
  App Slide ts -> slideLoop (map lowerGen ts)
  App op ts -> App op (map lowerGen ts)
  Rec n d b -> Rec n d (lowerGen b)
  t -> t

-- | @biquad~@ as a History loop, in 'opStep''s order of operations.
biquadLoop :: [Term] -> Term
biquadLoop ts@[x, a0, a1, a2, b1, b2] = Rec n 1 (sub' (sub' (add (add (mul a0 x) (mul a1 (dly 1 x))) (mul a2 (dly 2 x))) (mul b1 y)) (mul b2 (dly 1 y)))
  where
    n = freshLoop ts
    y = Hist n
    add a b = app Add [a, b]
    sub' a b = app Sub [a, b]
    mul a b = app Mul [a, b]
    dly d t = app (Delay d) [t]
biquadLoop ts = error ("MaxGen.Signal.biquadLoop: bad arity " <> show (length ts))

-- | @slide~@ as a History loop: @y + d / max(switch(gt(d, 0), up, down), 1)@.
-- It selects one slide value; summing a term per branch let a NaN in the
-- unused one reach the output.
slideLoop :: [Term] -> Term
slideLoop ts@[x, up, down] = Rec n 1 (app Add [y, app Div [d, app Max [app Switch [app Gt [d, Const 0], up, down], Const 1]]])
  where
    n = freshLoop ts
    y = Hist n
    d = app Sub [x, y]
slideLoop ts = error ("MaxGen.Signal.slideLoop: bad arity " <> show (length ts))

-- | A loop id that neither shadows a loop variable the terms read nor
-- collides with a loop inside them.
freshLoop :: [Term] -> Int
freshLoop = (1 +) . maximum . (0 :) . map top
  where
    top = \case
      Rec m _ b -> P.max m (top b)
      Hist m -> m
      App _ ts -> maximum (0 : map top ts)
      _ -> 0

-- | A @gen.codebox~@ with hand-written code and stated port counts; unchecked.
rawGen :: Int -> Int -> Text -> Patch s BoxId
rawGen nIn nOut code0 =
  addBox "gen.codebox~" (P.max 1 nIn) (P.max 1 nOut) (codeboxSize code) Nothing
      ( KM.fromList
          [ "code" .= code
          , "fontname" .= ("<Monospaced>" :: Text)
          , "fontsize" .= (12.0 :: Double)
          , "outlettype" .= replicate (P.max 1 nOut) ("signal" :: Text)
          ]
      )
  where
    code = T.replace "\n" "\r\n" code0

-- | py2max's measured codebox size (Max 9, 12pt monospaced).
codeboxSize :: Text -> (Double, Double)
codeboxSize code = (P.max 100 (gutter + 7.2 * cols + 36), 23 + 14 * fromIntegral (length ls) + 16)
  where
    ls = case T.lines (T.replace "\r\n" "\n" code) of [] -> [""]; xs -> xs
    cols = fromIntegral (maximum (map T.length ls))
    gutter = 22 + 7.2 * fromIntegral (length (show (length ls)))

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
      (inner, ()) = runPatch (mspBody nIn (compile outs))
  unsafeNode <$> subpatcherBox (T.pack (symbolVal (Proxy @name))) nIn nOut inner

mspBody :: Int -> Graph -> Patch t ()
mspBody nIn (Graph nodes _ outs) = do
  inlets <- replicateM nIn inletBox
  let table = M.fromList nodes
      constOf i = case table M.! i of GConst c -> Just c; _ -> Nothing
  built <- go constOf inlets M.empty nodes
  outlets <- forM outs (const outletBox)
  sigs <- constSources constOf built outs
  zipWithM_ (\o v -> addLine (sigs M.! v, 0) (o, 0)) outlets outs
  where
    -- box for each op node, in dependency order
    go :: (Int -> Maybe Double) -> [BoxId] -> Map Int BoxId -> [(Int, GNode)] -> Patch t (Map Int BoxId)
    go _ _ acc [] = pure acc
    go constOf inlets acc ((i, g) : rest) = case g of
      GInput k -> go constOf inlets (M.insert i (inlets !! (k - 1)) acc) rest
      GConst _ -> go constOf inlets acc rest
      GHist _ -> error "MaxGen.Signal.msp: loop in a NoLoop graph"
      GApp op args -> do
        let (name, as, wires) = mspPlan op (map (\j -> (j, constOf j)) args)
        b <- mspBox name as
        let acc' = M.insert i b acc
        srcs <- constSources constOf acc' (map fst wires)
        forM_ wires $ \(j, inlet) -> addLine (srcs M.! j, 0) (b, inlet)
        go constOf inlets acc' rest

-- | Sources for nodes, adding a @sig~@ box for each constant among them.
constSources :: (Int -> Maybe Double) -> Map Int BoxId -> [Int] -> Patch t (Map Int BoxId)
constSources constOf = foldr step . pure
  where
    step j macc = do
      acc <- macc
      case (M.lookup j acc, constOf j) of
        (Just _, _) -> pure acc
        (Nothing, Just c) -> (\b -> M.insert j b acc) <$> mspBox "sig~" [c]
        (Nothing, Nothing) -> error "MaxGen.Signal.msp: node used before it was built"

-- | Object name, arguments, and which node feeds which inlet. A constant
-- operand becomes an argument where the object takes one.
mspPlan :: Op -> [(Int, Maybe Double)] -> (Text, [Double], [(Int, Int)])
mspPlan op args = case (op, args) of
  (Noise _, []) -> ("noise~", [], [])
  (Delay n, [(x, _)]) -> ("delay~", [fromIntegral n, fromIntegral n], [(x, 0)])
  (Biquad, (x, _) : cs) -> withParams "biquad~" 0 x cs
  (Slide, (x, _) : cs) -> withParams "slide~" 1 x cs
  (_, [(_, Just c)]) | op `elem` [Cycle, Phasor] -> (oscName, [c], [])
  (_, [(x, _)]) -> (unaryName, [], [(x, 0)])
  (Clip, [(x, _), lo, hi]) ->
    ("clip~", [fromMaybe 0 (snd lo), fromMaybe 1 (snd hi)], [(x, 0)] <> [(j, k) | ((j, Nothing), k) <- [(lo, 1), (hi, 2)]])
  (_, [(a, _), (_, Just c)]) -> (binName, [c], [(a, 0)])
  (_, [(_, Just c), (b, _)])
    | op `elem` [Add, Mul, Min, Max] -> (binName, [c], [(b, 0)])
    | otherwise -> (revName, [c], [(b, 0)])
  (_, [(a, _), (b, _)]) -> (binName, [], [(a, 0), (b, 1)])
  _ -> error ("MaxGen.Signal.mspPlan: bad arity for " <> show op)
  where
    oscName = if op == Cycle then "cycle~" else "phasor~"
    unaryName = case op of
      Cycle -> "cycle~"
      Phasor -> "phasor~"
      Tanh -> "tanh~"
      Mtof -> "mtof~"
      Abs -> "abs~"
      Sqrt -> "sqrt~"
      _ -> error ("MaxGen.Signal.mspPlan: not unary: " <> show op)
    binName = case op of
      Add -> "+~"
      Sub -> "-~"
      Mul -> "*~"
      Div -> "/~"
      Min -> "minimum~"
      Max -> "maximum~"
      _ -> error ("MaxGen.Signal.mspPlan: not binary: " <> show op)
    revName = if op == Sub then "!-~" else "!/~"
    -- constants as arguments (@dflt@ under a cord); signals to inlets 1..
    withParams name dflt x cs = (name, [fromMaybe dflt c | (_, c) <- cs], (x, 0) : [(j, k) | ((j, Nothing), k) <- zip cs [1 ..]])

-- | An MSP box; port counts come from the generated signatures.
mspBox :: Text -> [Double] -> Patch t BoxId
mspBox name args =
  addBox "newobj" nIn nOut (boxWidthFor 12 (P.max nIn nOut) txt, 22) (Just txt) $
    KM.fromList ["outlettype" .= replicate nOut ("signal" :: Text)]
  where
    txt = T.unwords (name : map num args)
    (nIn, nOut) = case M.lookup name portTable of
      Just sig -> (length (sigIns sig), length (sigOuts sig))
      Nothing -> error ("MaxGen.Signal: no signature for " <> T.unpack name)

portTable :: Map Text Signature
portTable = M.fromList [(sigName s, s) | s <- O.signatures]

tshow :: Show a => a -> Text
tshow = T.pack . show

-- | @440@ rather than @440.0@.
num :: Double -> Text
num c
  | c == fromInteger r, P.abs c < 1e15 = atomText (AInt r)
  | otherwise = atomText (AFloat c)
  where
    r = round c
