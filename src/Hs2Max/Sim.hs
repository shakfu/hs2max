-- | Offline evaluation of signal graphs and of what the backends emit.
--
-- 'evalGraph' runs a compiled graph. 'runGen' runs gen code text and
-- 'runMSP' runs an MSP patcher; each parses what the backend wrote rather
-- than re-reading the graph, so comparing them with 'evalGraph' checks the
-- code generators. All three share 'opStep' for arithmetic, oscillators and
-- filters: the comparison tests translation, not Max's DSP. gen has no filter
-- operators, so its comparison also checks the History expansion.
--
-- The reference ('evalGraph') runs at 48 kHz. @cycle@ and @phasor@ output
-- the phase, then advance it, wrapping into [0, 1). Division by zero and the
-- square root of a negative number give 0. Noise is an LCG seeded 1, 2, ...
-- in creation order; only its range matches Max.
--
-- 'runGen' and 'runMSP' model what Max did on @make probe@ (Max 9):
--
-- * gen @phasor@ advances, then outputs; gen @sqrt@ of a negative is NaN.
-- * MSP @phasor~@ subtracts 1 once when the phase passes 1: it can output
--   exactly 1, and above the sample rate it grows without bound.
module Hs2Max.Sim
  ( sampleRate
  , simulate
  , simulateMSP
  , evalGraph
  , PhasorWrap (..)
  , runGen
  , runMSP
  , opStep
  , Inst (..)
  ) where

import Data.Bits (shiftR)
import Data.Char (isDigit)
import Data.List (foldl', sortOn, transpose)
import Data.Map.Strict (Map)
import Data.Map.Strict qualified as M
import Data.Maybe (fromMaybe, listToMaybe, mapMaybe)
import Data.Sequence (Seq, (|>))
import Data.Sequence qualified as Seq
import Data.Text (Text)
import Data.Text qualified as T
import Data.Word (Word64)
import Hs2Max.Signal (GNode (..), Graph (..), LoopVar (..), Op (..), Sig, compile, term)
import Hs2Max.Typed (Msg (..))
import Hs2Max.Types

sampleRate :: Double
sampleRate = 48000

-- | Render expressions for @n@ samples. @inputs !! (k - 1)@ feeds input @k@.
simulate :: Int -> [[Double]] -> [Sig l 'Signal] -> [[Double]]
simulate n inputs = evalGraph WrapReference n inputs . compile . map term

-- | 'simulate' with MSP's @phasor~@ wrap (see above). 'runMSP' should match
-- this exactly; 'simulate' only while the phase stays below 1.
simulateMSP :: Int -> [[Double]] -> [Sig l 'Signal] -> [[Double]]
simulateMSP n inputs = evalGraph WrapMSP n inputs . compile . map term

-- | How @phasor@ wraps its phase: into [0, 1), or as MSP's @phasor~@ does.
data PhasorWrap = WrapReference | WrapMSP
  deriving (Eq, Show)

-- * Shared operations

-- | Per-instance state of a stateful operation.
data Inst = INone | IPhase !Double | IPhaseGen !Double | IPhaseMSP !Double | IRng !Word64 | IBuf !(Seq Double)
  | IBiquad !Double !Double !Double !Double -- ^ x[-1] x[-2] y[-1] y[-2]
  | ISlide !Double -- ^ y[-1]
  deriving (Eq, Show)

-- | Initial state; @k@ seeds a noise generator.
initInst :: Op -> Word64 -> Inst
initInst op k = case op of
  Cycle -> IPhase 0
  Phasor -> IPhase 0
  Noise _ -> IRng k
  Delay n -> IBuf (Seq.replicate n 0)
  Biquad -> IBiquad 0 0 0 0
  Slide -> ISlide 0
  _ -> INone

-- | One sample of an operation: inputs in argument order.
opStep :: Op -> Inst -> [Double] -> (Double, Inst)
opStep op st xs = case (op, xs, st) of
  (Add, [a, b], _) -> (a + b, st)
  (Sub, [a, b], _) -> (a - b, st)
  (Mul, [a, b], _) -> (a * b, st)
  (Div, [a, b], _) -> (if b == 0 then 0 else a / b, st)
  (Min, [a, b], _) -> (min a b, st)
  (Max, [a, b], _) -> (max a b, st)
  (Tanh, [a], _) -> (tanh a, st)
  (Clip, [x, lo, hi], _) -> (min hi (max lo x), st) -- Max gives hi when lo > hi
  (Mtof, [m], _) -> (440 * 2 ** ((m - 69) / 12), st)
  (Abs, [a], _) -> (abs a, st)
  (Sqrt, [a], _) -> (if a < 0 then 0 else sqrt a, st)
  (Exp, [a], _) -> (exp a, st)
  (Log, [a], _) -> (log a, st) -- the front ends keep a above 0
  (Sin, [a], _) -> (sin a, st)
  (Cos, [a], _) -> (cos a, st)
  (Tan, [a], _) -> (tan a, st)
  (Pow, [a, b], _) -> (power a b, st)
  (Floor, [a], _) -> (whole floor a, st)
  (Trunc, [a], _) -> (whole truncate a, st)
  (SampleRate, [], _) -> (sampleRate, st)
  (MsToSamps, [a], _) -> (a * sampleRate / 1000, st)
  (Gt, [a, b], _) -> (if a > b then 1 else 0, st)
  (Lt, [a, b], _) -> (if a < b then 1 else 0, st)
  (Equal, [a, b], _) -> (if a == b then 1 else 0, st)
  (Neq, [a, b], _) -> (if a /= b then 1 else 0, st)
  -- selector~: control 1..n passes that input, 0 or below gives 0, above n the last
  (Selector, k : ins@(_ : _), _) ->
    let i = truncate k :: Integer
     in (if i <= 0 then 0 else ins !! fromIntegral (min i (fromIntegral (length ins)) - 1), st)
  (Switch, [c, a, b], _) -> (if c /= 0 then a else b, st)
  (Cycle, [f], IPhase p) -> (cos (2 * pi * p), IPhase (advance p f))
  (Phasor, [f], IPhase p) -> (p, IPhase (advance p f))
  (Phasor, [f], IPhaseGen p) -> let q = advance p f in (q, IPhaseGen q)
  (Phasor, [f], IPhaseMSP p) -> (p, IPhaseMSP (wrapMSP (p + f / sampleRate)))
  (Noise _, [], IRng s) -> let s' = s * 6364136223846793005 + 1442695040888963407 in (fromIntegral (s' `shiftR` 11) / 2 ^ (53 :: Int) * 2 - 1, IRng s')
  (Delay _, [x], IBuf b) -> case Seq.viewl b of
    y Seq.:< rest -> (y, IBuf (rest |> x))
    Seq.EmptyL -> (x, st)
  (Biquad, [x, a0, a1, a2, b1, b2], IBiquad x1 x2 y1 y2) ->
    let y = a0 * x + a1 * x1 + a2 * x2 - b1 * y1 - b2 * y2 in (y, IBiquad x x1 y y1)
  (Slide, [x, up, down], ISlide y1) ->
    let d = x - y1
        y = y1 + d / (if d > 0 then max up 1 else max down 1)
     in (y, ISlide y)
  _ -> error ("Hs2Max.Sim.opStep: bad call " <> show (op, length xs, st))
  where
    -- Max gives 0 where the result is infinite or undefined
    power a b = let y = a ** b in if isNaN y || isInfinite y then 0 else y
    whole :: (Double -> Integer) -> Double -> Double
    whole f a = if isNaN a || isInfinite a then a else fromInteger (f a)
    advance p f
      | isNaN q || isInfinite q = 0
      | otherwise = q - fromIntegral (floor q :: Integer)
      where
        q = p + f / sampleRate
    wrapMSP q
      | isNaN q || isInfinite q = 0
      | q > 1 = q - 1
      | q < 0 = q - fromIntegral (floor q :: Integer)
      | otherwise = q

-- | Instance states in creation order, numbering noise generators 1, 2, ...
initAll :: Ord k => [(k, Op)] -> Map k Inst -> Map k Inst
initAll = go 1
  where
    go _ [] acc = acc
    go k ((i, op) : rest) acc = case op of
      Noise _ -> go (k + 1) rest (M.insert i (initInst op k) acc)
      _ -> go k rest (M.insert i (initInst op k) acc)

-- | Sample @t@ of input @k@, 0 past its end. Inputs are 'Seq's so a lookup
-- does not walk the list.
sampleAt :: [Seq Double] -> Int -> Int -> Double
sampleAt inputs k t = fromMaybe 0 (listToMaybe (drop (k - 1) inputs) >>= Seq.lookup t)

-- * Reference

-- | Run a compiled graph for @n@ samples; one sample list per output.
evalGraph :: PhasorWrap -> Int -> [[Double]] -> Graph -> [[Double]]
evalGraph wrap n inputs0 (Graph nodes loops outs) = transpose (go 0 inst0 M.empty)
  where
    inputs = map Seq.fromList inputs0
    ops = [(i, op) | (i, GApp op _) <- nodes]
    inst0 = case wrap of
      WrapReference -> initAll ops M.empty
      WrapMSP -> M.fromList [(i, IPhaseMSP 0) | (i, Phasor) <- ops] `M.union` initAll ops M.empty
    delayOf = M.fromList [(lvId lv, lvDelay lv) | lv <- loops]
    go t inst hist
      | t == n = []
      | otherwise = map (env M.!) outs : go (t + 1) inst' hist'
      where
        (env, inst') = foldl' step (M.empty, inst) nodes
        step (e, s) (i, g) = case g of
          GConst c -> (M.insert i c e, s)
          GInput k -> (M.insert i (sampleAt inputs k t) e, s)
          GHist h -> (M.insert i (M.findWithDefault 0 (t - delayOf M.! h) (M.findWithDefault M.empty h hist)) e, s)
          GApp op args ->
            let (v, st) = opStep op (s M.! i) (map (e M.!) args)
             in (M.insert i v e, M.insert i st s)
        -- keep the last d values: sample t + 1 reads t + 1 - d
        hist' = foldl' (\m lv -> M.alter (Just . M.delete (t - lvDelay lv) . M.insert t (env M.! lvValue lv) . fromMaybe M.empty) (lvId lv) m) hist loops

-- * gen code

data GStmt = DeclHistory Text | DeclDelay Text Int | Assign Text GExpr | Write Text GExpr
  deriving (Show)

data GExpr = GNum Double | GVar Text | GBin Text GExpr GExpr | GCall Text [GExpr] | GRead Text Int
  deriving (Show)

-- | Run gen codebox text, the subset hs2max writes, for @n@ samples.
runGen :: Int -> [[Double]] -> Text -> Either String [[Double]]
runGen n inputs0 code = do
  stmts <- traverse parseStmt (filter (not . T.null) (map T.strip (T.lines (T.replace "\r\n" "\n" code))))
  let outNames = [o | Assign o _ <- stmts, "out" `T.isPrefixOf` o]
      hists0 = M.fromList [(h, 0) | DeclHistory h <- stmts]
      calls = [(ix, op) | (ix, Assign _ (GCall f _)) <- zip [0 :: Int ..] stmts, Just op <- [genOp f]]
      inst0 = M.map (\case IPhase _ -> IPhaseGen 0; i -> i) (initAll [c | c@(_, Phasor) <- calls] M.empty) `M.union` initAll calls M.empty
      outOrder = map snd (M.toList (M.fromList [(readInt (T.drop 3 o), o) | o <- outNames]))
      go t inst hists bufs
        | t == n = pure []
        | otherwise = do
            (env, inst', hists', bufs') <- runSample t inst hists bufs stmts
            rest <- go (t + 1) inst' hists' bufs'
            pure (map (\o -> M.findWithDefault 0 o env) outOrder : rest)
  transpose <$> go 0 inst0 hists0 M.empty
  where
    inputs = map Seq.fromList inputs0
    runSample t inst0 hists0 bufs0 stmts = foldl' (\acc (ix, s) -> acc >>= exec ix s) (Right (M.empty, inst0, hists0, bufs0)) (zip [0 ..] stmts)
      where
        sizes = M.fromList [(d, size) | DeclDelay d size <- stmts]
        exec ix s (env, inst, hists, bufs) = case s of
          DeclHistory _ -> Right (env, inst, hists, bufs)
          DeclDelay _ _ -> Right (env, inst, hists, bufs)
          Write d e -> do
            v <- eval env hists bufs e
            -- a Delay of size m reads at most m - 1 back
            let prune = maybe id (\m -> M.delete (t - m)) (M.lookup d sizes)
            Right (env, inst, hists, M.alter (Just . prune . M.insert t v . fromMaybe M.empty) d bufs)
          Assign x (GCall f args) | Just op <- genOp f -> do
            vs <- traverse (eval env hists bufs) args
            let (v0, st) = opStep op (inst M.! ix) vs
                v = case (op, vs) of
                  (Sqrt, [a]) | a < 0 -> 0 / 0
                  _ -> v0
            Right (store x v env hists, M.insert ix st inst, hists' x v hists, bufs)
          Assign x e -> do
            v <- eval env hists bufs e
            Right (store x v env hists, inst, hists' x v hists, bufs)
        store x v env hists = if M.member x hists then env else M.insert x v env
        hists' x v hists = if M.member x hists then M.insert x v hists else hists
        eval env hists bufs = \case
          GNum c -> Right c
          GVar v
            | v == "samplerate" -> Right sampleRate
            | Just k <- T.stripPrefix "in" v, T.all isDigit k, not (T.null k) -> Right (sampleAt inputs (readInt k) t)
            | Just h <- M.lookup v hists -> Right h
            | Just x <- M.lookup v env -> Right x
            | otherwise -> Left ("gen: unbound " <> T.unpack v)
          GRead d k -> Right (M.findWithDefault 0 (t - k) (M.findWithDefault M.empty d bufs))
          GBin o a b -> do
            x <- eval env hists bufs a
            y <- eval env hists bufs b
            case o of
              "+" -> Right (fst (opStep Add INone [x, y]))
              "-" -> Right (fst (opStep Sub INone [x, y]))
              "*" -> Right (fst (opStep Mul INone [x, y]))
              "/" -> Right (fst (opStep Div INone [x, y]))
              _ -> Left ("gen: operator " <> T.unpack o)
          GCall f _ -> Left ("gen: nested call " <> T.unpack f)

genOp :: Text -> Maybe Op
genOp = \case
  "cycle" -> Just Cycle
  "phasor" -> Just Phasor
  "noise" -> Just (Noise "")
  "tanh" -> Just Tanh
  "clip" -> Just Clip
  "mtof" -> Just Mtof
  "abs" -> Just Abs
  "sqrt" -> Just Sqrt
  "gt" -> Just Gt
  "lt" -> Just Lt
  "eq" -> Just Equal
  "neq" -> Just Neq
  "switch" -> Just Switch
  "min" -> Just Min
  "max" -> Just Max
  "exp" -> Just Exp
  "ln" -> Just Log
  "sin" -> Just Sin
  "cos" -> Just Cos
  "tan" -> Just Tan
  "pow" -> Just Pow
  "floor" -> Just Floor
  _ -> Nothing

parseStmt :: Text -> Either String GStmt
parseStmt line0
  | Just r <- T.stripPrefix "History " line = Right (DeclHistory (T.takeWhile (/= '(') r))
  | Just r <- T.stripPrefix "Delay " line, (d, size) <- T.breakOn "(" r =
      Right (DeclDelay d (readInt (T.takeWhile (/= ')') (T.drop 1 size))))
  | (d, r) <- T.breakOn ".write(" line, not (T.null r) =
      Write d <$> parseExpr (T.dropEnd 1 (T.drop (T.length ".write(") r))
  | (x, r) <- T.breakOn " = " line, not (T.null r) = Assign x <$> parseExpr (T.drop 3 r)
  | otherwise = Left ("gen: cannot parse " <> T.unpack line0)
  where
    line = T.dropWhileEnd (== ';') line0

parseExpr :: Text -> Either String GExpr
parseExpr e = case [(o, a, b) | o <- [" + ", " - ", " * ", " / "], let (a, b) = T.breakOn o e, not (T.null b)] of
  ((o, a, b) : _) -> GBin (T.strip o) <$> parseAtom a <*> parseAtom (T.drop 3 b)
  []
    | (f, r) <- T.breakOn "(" e, not (T.null r), not (".read" `T.isSuffixOf` f), ")" `T.isSuffixOf` e ->
        let inner = T.dropEnd 1 (T.drop 1 r)
         in GCall f <$> traverse parseAtom (if T.null inner then [] else T.splitOn ", " inner)
    | otherwise -> parseAtom e

parseAtom :: Text -> Either String GExpr
parseAtom a
  | (d, r) <- T.breakOn ".read(" a, not (T.null r) = Right (GRead d (readInt (T.dropEnd 1 (T.drop (T.length ".read(") r))))
  | [(c, "")] <- reads (T.unpack a) = Right (GNum c)
  | [(c, "")] <- reads (T.unpack a <> ".0") = Right (GNum c) -- an integer literal
  | T.all (\c -> c == '_' || isDigit c || ('a' <= c && c <= 'z')) a && not (T.null a) = Right (GVar a)
  | otherwise = Left ("gen: cannot parse atom " <> T.unpack a)

readInt :: Text -> Int
readInt t = case reads (T.unpack t) of
  [(k, "")] -> k
  _ -> error ("Hs2Max.Sim: not an integer: " <> T.unpack t)

-- * MSP

-- | Run an MSP patcher (the subset hs2max writes) for @n@ samples. Inlet
-- boxes are inputs and outlet boxes outputs, numbered by x as Max does.
runMSP :: Int -> [[Double]] -> Patcher -> Either String [[Double]]
runMSP n inputs0 p = do
  order <- topo
  objs <- traverse objOf [(boxId b, b) | b <- order, boxMaxclass b == "newobj"]
  let objMap = M.fromList objs
      inst0 = M.map (\case IPhase _ -> IPhaseMSP 0; i -> i) (initAll [(i, Phasor) | (i, (Phasor, _, _)) <- objs] M.empty) `M.union` initAll [(i, op) | (i, (op, _, _)) <- objs] M.empty
      go t inst
        | t == n = []
        | otherwise =
            let (env, inst') = foldl' (step t) (M.empty, inst) order
             in [sum [env M.! s | s <- sources (boxId o) 0] | o <- outlets] : go (t + 1) inst'
      step t (env, inst) b = case boxMaxclass b of
        "inlet" -> (M.insert (boxId b) (sampleAt inputs (inletIx M.! boxId b) t) env, inst)
        "newobj" ->
          let (op, args, feed) = objMap M.! boxId b
              inp k = case sources (boxId b) k of
                [] -> Nothing
                ss -> Just (sum (map (env M.!) ss))
              (v, st) = opStep op (inst M.! boxId b) (feed inp args)
           in (M.insert (boxId b) v env, M.insert (boxId b) st inst)
        _ -> (env, inst)
  Right (transpose (go 0 inst0))
  where
    inputs = map Seq.fromList inputs0
    bs = patBoxes p
    ports k = sortOn (rx . boxRect) [b | b <- bs, boxMaxclass b == k]
    inletIx = M.fromList (zip (map boxId (ports "inlet")) [1 ..])
    outlets = ports "outlet"
    cords = M.fromListWith (flip (<>)) [((d, k), [s]) | Patchline (s, _) (d, k) _ <- patLines p]
    sources b k = M.findWithDefault [] (b, k) cords
    topo = loop [] (map boxId bs)
      where
        deps b = [s | ((d, _), ss) <- M.toList cords, d == b, s <- ss]
        loop done [] = Right (mapMaybe (\i -> lookup i [(boxId b, b) | b <- bs]) (reverse done))
        loop done pending = case [b | b <- pending, all (`elem` done) (deps b)] of
          [] -> Left "msp: cycle among boxes"
          ready -> loop (reverse ready <> done) [b | b <- pending, b `notElem` ready]
    objOf (i, b) = do
      (name, args) <- case T.words (fromMaybe "" (boxText b)) of
        (w : ws) -> Right (w, map (\a -> case parseAtom a of Right (GNum c) -> c; _ -> 0) ws)
        [] -> Left "msp: empty object"
      spec <- maybe (Left ("msp: unknown object " <> T.unpack name)) Right (mspOp name)
      Right (i, spec args)

-- | An MSP object: its operation, and how inlets and arguments become the
-- operation's inputs. A connected inlet overrides the argument for it.
mspOp :: Text -> Maybe ([Double] -> (Op, [Double], (Int -> Maybe Double) -> [Double] -> [Double]))
mspOp name = case name of
  "+~" -> bin Add id
  "-~" -> bin Sub id
  "*~" -> bin Mul id
  "/~" -> bin Div id
  "minimum~" -> bin Min id
  "maximum~" -> bin Max id
  "!-~" -> bin Sub reverse
  "!/~" -> bin Div reverse
  ">~" -> bin Gt id
  "<~" -> bin Lt id
  "==~" -> bin Equal id
  "!=~" -> bin Neq id
  "selector~" -> Just (\as -> (Selector, as, \inp a -> [fromMaybe 0 (inp k) | k <- [0 .. round (arg 0 a)]]))
  "cycle~" -> osc Cycle
  "phasor~" -> osc Phasor
  "noise~" -> Just (\as -> (Noise "", as, \_ _ -> []))
  "tanh~" -> un Tanh
  "mtof~" -> un Mtof
  "abs~" -> un Abs
  "sqrt~" -> un Sqrt
  "log~" -> un Log
  "sinx~" -> un Sin
  "cosx~" -> un Cos
  "tanx~" -> un Tan
  "trunc~" -> un Trunc
  "mstosamps~" -> un MsToSamps
  "pow~" -> bin Pow reverse -- the exponent is at the left inlet
  "sig~" -> Just (\as -> (Add, as, \inp a -> [fromMaybe (arg 0 a) (inp 0), 0]))
  "clip~" -> Just (\as -> (Clip, as, \inp a -> [fromMaybe 0 (inp 0), fromMaybe (arg 0 a) (inp 1), fromMaybe (arg 1 a) (inp 2)]))
  "delay~" -> Just (\as -> (Delay (round (arg 1 as)), as, \inp _ -> [fromMaybe 0 (inp 0)]))
  "biquad~" -> params Biquad 5 0
  "slide~" -> params Slide 2 1
  _ -> Nothing
  where
    arg :: Int -> [Double] -> Double
    arg k as = fromMaybe 0 (lookup k (zip [0 ..] as))
    bin op order = Just (\as -> (op, as, \inp a -> order [fromMaybe 0 (inp 0), fromMaybe (arg 0 a) (inp 1)]))
    osc op = Just (\as -> (op, as, \inp a -> [fromMaybe (arg 0 a) (inp 0)]))
    un op = Just (\as -> (op, as, \inp _ -> [fromMaybe 0 (inp 0)]))
    -- input, then @n@ parameters: inlet k+1, else argument k, else @dflt@
    params op n dflt = Just (\as -> (op, as, \inp a -> fromMaybe 0 (inp 0) : [fromMaybe (fromMaybe dflt (lookup k (zip [0 ..] a))) (inp (k + 1)) | k <- [0 .. n - 1]]))
