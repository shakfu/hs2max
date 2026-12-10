-- | The signal expression compiler shared by "MaxGen.Signal" and
-- "MaxGen.Lite.Signal": terms, graph sharing, gen~ code and MSP box plans.
-- Base only, so MicroHs compiles it.
module MaxGen.Lite.Expr
  ( -- * Terms
    Op (..)
  , Term (..)
  , app
  , recTerm
  , hasLoop
    -- * Graph
  , GNode (..)
  , LoopVar (..)
  , Graph (..)
  , compile
    -- * gen~
  , lowerGen
  , genCode
  , crlf
  , codeboxSize
    -- * MSP
  , MspOps (..)
  , mspBody
  , num
  ) where

import Data.List (insert, intercalate)
import Data.Maybe (fromMaybe)
import Numeric (showFFloat)

data Op = Add | Sub | Mul | Div | Min | Max | Cycle | Phasor | Noise String | Tanh | Clip | Mtof | Abs | Sqrt | Delay Int | Biquad | Slide
  | Gt | Switch -- ^ gen only: from 'lowerGen'
  deriving (Eq, Ord, Show)

-- | The expression tree. @Hist n@ reads the delayed value of the enclosing
-- @Rec n d@, @d@ samples late; nested loops get distinct @n@.
data Term = Const Double | Input Int | App Op [Term] | Hist Int | Rec Int Int Term
  deriving (Eq, Ord, Show)

-- | 'App', folded when every argument is constant, the op is pure and the
-- result is finite: neither backend can write @Infinity@ or @NaN@ as a number.
app :: Op -> [Term] -> Term
app op ts = maybe (App op ts) Const (mapM constOf ts >>= fold op >>= finite)
  where
    finite c = if isNaN c || isInfinite c then Nothing else Just c
    constOf (Const c) = Just c
    constOf _ = Nothing

fold :: Op -> [Double] -> Maybe Double
fold op cs = case (op, cs) of
  (Add, [a, b]) -> Just (a + b)
  (Sub, [a, b]) -> Just (a - b)
  (Mul, [a, b]) -> Just (a * b)
  (Div, [a, b]) | b /= 0 -> Just (a / b)
  (Min, [a, b]) -> Just (min a b)
  (Max, [a, b]) -> Just (max a b)
  (Tanh, [a]) -> Just (tanh a)
  (Clip, [x, lo, hi]) -> Just (min hi (max lo x)) -- Max gives hi when lo > hi
  (Mtof, [m]) -> Just (440 * 2 ** ((m - 69) / 12))
  (Abs, [a]) -> Just (abs a)
  (Sqrt, [a]) | a >= 0 -> Just (sqrt a)
  (Gt, [a, b]) -> Just (if a > b then 1 else 0)
  (Switch, [c, a, b]) -> Just (if c /= 0 then a else b)
  _ -> Nothing -- oscillators, noise, division by zero

-- | A loop through a @d@-sample delay, @d >= 1@; @f@ gets the delayed output.
recTerm :: Int -> (Term -> Term) -> Term
recTerm d f = Rec n d body
  where
    -- Circular: n is one above every loop inside body, and finding those
    -- never reads Hist n (Axelsson and Claessen, "Using circular programs
    -- for higher-order syntax", ICFP 2013).
    body = f (Hist n)
    n = 1 + top body
    top (Rec m _ _) = m
    top (App _ ts) = maximum (0 : map top ts)
    top _ = 0

hasLoop :: Term -> Bool
hasLoop (Rec _ _ _) = True
hasLoop (App _ ts) = any hasLoop ts
hasLoop _ = False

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
  { csNodes :: [(GNode, Int)]
  , csRecs :: [(([(Int, Int)], Term), Int)]
  , csOrder :: [(Int, GNode)] -- newest first
  , csLoops :: [LoopVar]
  , csNextLoop :: Int
  }

newtype C a = C (CS -> (a, CS))

instance Functor C where
  fmap f (C g) = C (\s -> let (a, s') = g s in (f a, s'))

instance Applicative C where
  pure a = C (\s -> (a, s))
  cf <*> ca = cf >>= \f -> fmap f ca

instance Monad C where
  C g >>= k = C (\s -> let (a, s') = g s; C h = k a in h s')

getsC :: (CS -> a) -> C a
getsC f = C (\s -> (f s, s))

modifyC :: (CS -> CS) -> C ()
modifyC f = C (\s -> ((), f s))

-- | Merge equal subterms and name loop variables. Time is linear in the
-- expanded tree, so a term reused many levels deep is walked once per use.
compile :: [Term] -> Graph
compile roots = Graph (reverse (csOrder st)) (reverse (csLoops st)) outs
  where
    C run = mapM (go []) roots
    (outs, st) = run (CS [] [] [] [] 1)
    -- env: loop number to loop variable, sorted, so equal envs compare equal
    go :: [(Int, Int)] -> Term -> C Int
    go env t = case t of
      Const c -> intern (GConst c)
      Input i -> intern (GInput i)
      Hist n -> intern (GHist (fromMaybe (error ("MaxGen.Lite.Expr.compile: unbound loop " ++ show n)) (lookup n env)))
      App op ts -> mapM (go env) ts >>= intern . GApp op
      Rec n d body -> do
        seen <- getsC (lookup (env, t) . csRecs)
        case seen of
          Just i -> pure i
          Nothing -> do
            h <- getsC csNextLoop
            modifyC (\s -> s {csNextLoop = h + 1})
            -- lowerGen's loops can reuse an outer number: the inner one shadows it
            v <- go (insert (n, h) (filter ((/= n) . fst) env)) body
            modifyC (\s -> s {csRecs = ((env, t), v) : csRecs s, csLoops = LoopVar h d v : csLoops s})
            pure v
    intern g = do
      seen <- getsC (lookup g . csNodes)
      case seen of
        Just i -> pure i
        Nothing -> do
          i <- getsC (length . csNodes)
          modifyC (\s -> s {csNodes = (g, i) : csNodes s, csOrder = (i, g) : csOrder s})
          pure i

-- * gen~

-- | Rewrite operations whose gen operator differs from MSP (measured by
-- @make probe@): gen @phasor@ runs a sample ahead of @phasor~@, and gen
-- @sqrt@ of a negative is NaN where @sqrt~@ gives 0. Expand @biquad@ and
-- @slide@, which have no single gen operator, into loops.
lowerGen :: Term -> Term
lowerGen t = case t of
  App Phasor [f] -> App (Delay 1) [App Phasor [lowerGen f]]
  App Sqrt [x] -> App Sqrt [App Max [lowerGen x, Const 0]]
  App Biquad ts -> biquadLoop (map lowerGen ts)
  App Slide ts -> slideLoop (map lowerGen ts)
  App op ts -> App op (map lowerGen ts)
  Rec n d b -> Rec n d (lowerGen b)
  _ -> t

-- | @biquad~@ as a History loop, in the simulator's order of operations.
biquadLoop :: [Term] -> Term
biquadLoop ts@[x, a0, a1, a2, b1, b2] = Rec n 1 (sub' (sub' (add (add (mul a0 x) (mul a1 (dly 1 x))) (mul a2 (dly 2 x))) (mul b1 y)) (mul b2 (dly 1 y)))
  where
    n = freshLoop ts
    y = Hist n
    add a b = app Add [a, b]
    sub' a b = app Sub [a, b]
    mul a b = app Mul [a, b]
    dly d u = app (Delay d) [u]
biquadLoop ts = error ("MaxGen.Lite.Expr.biquadLoop: bad arity " ++ show (length ts))

-- | @slide~@ as a History loop: @y + d / max(switch(gt(d, 0), up, down), 1)@.
-- It selects one slide value; summing a term per branch let a NaN in the
-- unused one reach the output.
slideLoop :: [Term] -> Term
slideLoop ts@[x, up, down] = Rec n 1 (app Add [y, app Div [d, app Max [app Switch [app Gt [d, Const 0], up, down], Const 1]]])
  where
    n = freshLoop ts
    y = Hist n
    d = app Sub [x, y]
slideLoop ts = error ("MaxGen.Lite.Expr.slideLoop: bad arity " ++ show (length ts))

-- | A loop id that neither shadows a loop variable the terms read nor
-- collides with a loop inside them.
freshLoop :: [Term] -> Int
freshLoop = (1 +) . maximum . (0 :) . map top
  where
    top (Rec m _ b) = max m (top b)
    top (Hist m) = m
    top (App _ ts) = maximum (0 : map top ts)
    top _ = 0

-- | GenExpr for a gen codebox, reading @in1..inN@ and writing @out1..@.
genCode :: Int -> Graph -> String
genCode nIn (Graph nodes loops outs) =
  unlines $
    [loopDecl lv | lv <- loops]
      ++ ["Delay d" ++ show i ++ "(" ++ show (n + 1) ++ ");" | (i, GApp (Delay n) _) <- nodes]
      ++ concat [stmt i g | (i, g@(GApp _ _)) <- nodes]
      ++ [loopWrite lv | lv <- loops]
      ++ ["out" ++ show k ++ " = " ++ ref v ++ ";" | (k, v) <- zip [1 :: Int ..] outs]
      -- an inlet's count comes from the code, so name every input
      ++ ["unused_in" ++ show k ++ " = in" ++ show k ++ ";" | k <- [1 .. nIn], k `notElem` used]
  where
    used = [k | (_, GInput k) <- nodes]
    node i = fromMaybe (error ("MaxGen.Lite.Expr.genCode: no node " ++ show i)) (lookup i nodes)
    loopOf h = head [lv | lv <- loops, lvId lv == h]
    -- a one-sample loop is a History; a longer one a Delay read before write
    loopDecl (LoopVar h 1 _) = "History h" ++ show h ++ ";"
    loopDecl (LoopVar h d _) = "Delay h" ++ show h ++ "(" ++ show (d + 1) ++ ");"
    loopWrite (LoopVar h 1 v) = "h" ++ show h ++ " = " ++ ref v ++ ";"
    loopWrite (LoopVar h _ v) = "h" ++ show h ++ ".write(" ++ ref v ++ ");"
    stmt i g = case g of
      GApp (Delay n) [x] ->
        ["d" ++ show i ++ ".write(" ++ ref x ++ ");", var i ++ " = d" ++ show i ++ ".read(" ++ show n ++ ");"]
      _ -> [var i ++ " = " ++ rhs g ++ ";"]
    var i = "v" ++ show i
    ref i = case node i of
      GConst c -> num c
      GInput k -> "in" ++ show k
      GHist h -> case lvDelay (loopOf h) of
        1 -> "h" ++ show h
        d -> "h" ++ show h ++ ".read(" ++ show d ++ ")"
      GApp _ _ -> var i
    rhs g = case g of
      GApp op args -> case (op, map ref args) of
        (Add, [a, b]) -> a ++ " + " ++ b
        (Sub, [a, b]) -> a ++ " - " ++ b
        (Mul, [a, b]) -> a ++ " * " ++ b
        (Div, [a, b]) -> a ++ " / " ++ b
        (Noise _, []) -> "noise()"
        (_, as) -> genName op ++ "(" ++ intercalate ", " as ++ ")"
      _ -> error ("MaxGen.Lite.Expr.genCode: not an op: " ++ show g)

genName :: Op -> String
genName op = case op of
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
  _ -> error ("MaxGen.Lite.Expr.genName: no gen function for " ++ show op)

-- | Max saves codebox text with CRLF line ends.
crlf :: String -> String
crlf = concatMap (\c -> if c == '\n' then "\r\n" else [c])

-- | py2max's measured codebox size (Max 9, 12pt monospaced), for CRLF code.
codeboxSize :: String -> (Double, Double)
codeboxSize code = (max 100 (gutter + 7.2 * cols + 36), 23 + 14 * fromIntegral (length ls) + 16)
  where
    ls = case lines (filter (/= '\r') code) of [] -> [""]; xs -> xs
    cols = fromIntegral (maximum (map length ls))
    gutter = 22 + 7.2 * fromIntegral (length (show (length ls)))

-- * MSP

-- | How a front end makes the boxes and cords of an MSP subpatcher.
data MspOps m b = MspOps
  { opInlet :: m b
  , opOutlet :: m b
  , opBox :: String -> [Double] -> m b -- ^ object name, arguments
  , opLine :: (b, Int) -> (b, Int) -> m ()
  }

-- | The inside of an MSP subpatcher computing a loop-free graph.
mspBody :: Monad m => MspOps m b -> Int -> Graph -> m ()
mspBody ops nIn (Graph nodes _ outs) = do
  inlets <- sequence (replicate nIn (opInlet ops))
  built <- go inlets [] nodes
  outlets <- mapM (const (opOutlet ops)) outs
  sigs <- constSources ops constOf built outs
  sequence_ [opLine ops (at sigs v, 0) (o, 0) | (o, v) <- zip outlets outs]
  where
    constOf i = case lookup i nodes of
      Just (GConst c) -> Just c
      _ -> Nothing
    -- box for each op node, in dependency order
    go _ acc [] = pure acc
    go inlets acc ((i, g) : rest) = case g of
      GInput k -> go inlets ((i, inlets !! (k - 1)) : acc) rest
      GConst _ -> go inlets acc rest
      GHist _ -> error "MaxGen.Lite.Expr.mspBody: loop in an MSP graph"
      GApp op args -> do
        let (name, as, wires) = mspPlan op [(j, constOf j) | j <- args]
        b <- opBox ops name as
        let acc' = (i, b) : acc
        srcs <- constSources ops constOf acc' (map fst wires)
        sequence_ [opLine ops (at srcs j, 0) (b, inlet) | (j, inlet) <- wires]
        go inlets acc' rest

at :: [(Int, b)] -> Int -> b
at m j = fromMaybe (error ("MaxGen.Lite.Expr: node " ++ show j ++ " has no box")) (lookup j m)

-- | Sources for nodes, adding a @sig~@ box for each constant among them.
constSources :: Monad m => MspOps m b -> (Int -> Maybe Double) -> [(Int, b)] -> [Int] -> m [(Int, b)]
constSources ops constOf acc0 = foldr step (pure acc0)
  where
    step j macc = do
      acc <- macc
      case (lookup j acc, constOf j) of
        (Just _, _) -> pure acc
        (Nothing, Just c) -> (\b -> (j, b) : acc) <$> opBox ops "sig~" [c]
        (Nothing, Nothing) -> error "MaxGen.Lite.Expr.mspBody: node used before it was built"

-- | Object name, arguments, and which node feeds which inlet. A constant
-- operand becomes an argument where the object takes one.
mspPlan :: Op -> [(Int, Maybe Double)] -> (String, [Double], [(Int, Int)])
mspPlan op args = case (op, args) of
  (Noise _, []) -> ("noise~", [], [])
  (Delay n, [(x, _)]) -> ("delay~", [fromIntegral n, fromIntegral n], [(x, 0)])
  (Biquad, (x, _) : cs) -> withParams "biquad~" 0 x cs
  (Slide, (x, _) : cs) -> withParams "slide~" 1 x cs
  (_, [(_, Just c)]) | op `elem` [Cycle, Phasor] -> (oscName, [c], [])
  (_, [(x, _)]) -> (unaryName, [], [(x, 0)])
  (Clip, [(x, _), lo, hi]) ->
    ("clip~", [fromMaybe 0 (snd lo), fromMaybe 1 (snd hi)], (x, 0) : [(j, k) | ((j, Nothing), k) <- [(lo, 1), (hi, 2)]])
  (_, [(a, _), (_, Just c)]) -> (binName, [c], [(a, 0)])
  (_, [(_, Just c), (b, _)])
    | op `elem` [Add, Mul, Min, Max] -> (binName, [c], [(b, 0)])
    | otherwise -> (revName, [c], [(b, 0)])
  (_, [(a, _), (b, _)]) -> (binName, [], [(a, 0), (b, 1)])
  _ -> error ("MaxGen.Lite.Expr.mspPlan: bad arity for " ++ show op)
  where
    oscName = if op == Cycle then "cycle~" else "phasor~"
    unaryName = case op of
      Cycle -> "cycle~"
      Phasor -> "phasor~"
      Tanh -> "tanh~"
      Mtof -> "mtof~"
      Abs -> "abs~"
      Sqrt -> "sqrt~"
      _ -> error ("MaxGen.Lite.Expr.mspPlan: not unary: " ++ show op)
    binName = case op of
      Add -> "+~"
      Sub -> "-~"
      Mul -> "*~"
      Div -> "/~"
      Min -> "minimum~"
      Max -> "maximum~"
      _ -> error ("MaxGen.Lite.Expr.mspPlan: not binary: " ++ show op)
    revName = if op == Sub then "!-~" else "!/~"
    -- constants as arguments (dflt under a cord); signals to inlets 1..
    withParams name dflt x cs = (name, [fromMaybe dflt c | (_, c) <- cs], (x, 0) : [(j, k) | ((j, Nothing), k) <- zip cs [1 ..]])

-- | @440@ rather than @440.0@.
num :: Double -> String
num c
  | c == fromInteger r && abs c < 1e15 = show r
  | otherwise = showFFloat Nothing c ""
  where
    r = round c :: Integer
