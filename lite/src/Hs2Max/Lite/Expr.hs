-- | The signal expression compiler shared by "Hs2Max.Signal" and
-- "Hs2Max.Lite.Signal": terms, graph sharing, gen~ code and MSP box plans.
-- Base only, so MicroHs compiles it.
module Hs2Max.Lite.Expr
  ( -- * Terms
    Op (..)
  , Term (Const, Input)
  , app
  , finite
  , notFinite
  , recTerms
  , hasLoop
    -- * Graph
  , GNode (..)
  , LoopVar (..)
  , Graph (..)
  , compile
    -- * gen~
  , lowerGen
  , lowerMSP
  , genCode
  , crlf
  , codeboxSize
    -- * MSP
  , MspOps (..)
  , mspBody
  , mspPorts
  , num
  ) where

import Data.Bits (shiftL, shiftR, xor)
import Data.List (insert, intercalate)
import Data.Maybe (fromMaybe)
import Data.Word (Word64)
import Numeric (showFFloat)

data Op = Add | Sub | Mul | Div | Min | Max | Cycle | Phasor | Noise String | Tanh | Clip | Mtof | Abs | Sqrt | Delay Int | Biquad | Slide
  | Exp | Log | Sin | Cos | Tan | Pow | Floor | SampleRate
  | Gt | Lt | Equal -- ^ 1 when true, else 0
  | Switch -- ^ @switch(c, a, b)@: @a@ when @c /= 0@, else @b@
  | Neq | Selector | Trunc | MsToSamps -- ^ MSP only: from 'lowerMSP'
  deriving (Eq, Ord, Show)

-- | The expression tree. @Rec n [(d0, t0), (d1, t1), ..] out@ closes loops
-- @n@, @n + 1@, ..: inside it, @Hist (n + i)@ is the value of @ti@, @di@
-- samples earlier, so the loops can read each other. Its own value is @out@.
-- Nested loops get distinct numbers.
--
-- A value reused in an expression is one heap object, but a walk over the
-- tree visits it once per use: 64 levels of @v + v@ are 2^64 visits. 'App'
-- and 'Rec' carry a structural hash, so passes memoize by hash and visit
-- each distinct subterm once. Two different subterms with equal 64-bit
-- hashes would be merged; the chance is about n^2 / 2^65 for n subterms.
data Term = Const Double | Input Int | App Meta Op [Term] | Hist Int | Rec Meta Int [(Int, Term)] Term
  deriving (Show)

-- | Built from the children in O(1), lazily: 'recTerms' reads 'mRecTop'
-- before the hash of its body can be computed.
data Meta = Meta
  { mHash :: Word64
  , mRecTop :: Int -- ^ largest loop number inside, for 'recTerms'
  , mIdTop :: Int -- ^ largest loop number inside or read, for 'freshLoop'
  , mLoop :: Bool
  }

instance Show Meta where
  showsPrec _ _ = showString "_"

-- | 'App' without folding.
mkApp :: Op -> [Term] -> Term
mkApp op ts =
  App
    (Meta (foldl combine (combine 4 (hashString (show op))) (map hashOf ts)) (maximum (0 : map recTop ts)) (maximum (0 : map idTop ts)) (any hasLoop ts))
    op
    ts

mkRec :: Int -> [(Int, Term)] -> Term -> Term
mkRec n ls out = Rec (Meta (combine (hashLoops n ls) (hashOf out)) top (maximum (top : map idTop (out : map snd ls))) True) n ls out
  where
    top = n + length ls - 1

-- | The hash of a 'Rec' without its output: outputs of one group share it.
hashLoops :: Int -> [(Int, Term)] -> Word64
hashLoops n = foldl (\h (d, b) -> combine (combine h (fromIntegral d)) (hashOf b)) (combine 5 (fromIntegral n))

hashOf :: Term -> Word64
hashOf t = case t of
  Const c -> let (m, e) = decodeFloat c in combine (combine 1 (fromInteger m)) (fromIntegral e)
  Input i -> combine 2 (fromIntegral i)
  Hist n -> combine 3 (fromIntegral n)
  App m _ _ -> mHash m
  Rec m _ _ _ -> mHash m

recTop, idTop :: Term -> Int
recTop t = case t of
  App m _ _ -> mRecTop m
  Rec m _ _ _ -> mRecTop m
  _ -> 0
idTop t = case t of
  App m _ _ -> mIdTop m
  Rec m _ _ _ -> mIdTop m
  Hist n -> n
  _ -> 0

-- | Order-sensitive: @combine (combine h a) b@ differs from the swapped order.
combine :: Word64 -> Word64 -> Word64
combine h x = mix (h `xor` (x + 0x9e3779b97f4a7c15 + (h `shiftL` 6) + (h `shiftR` 2)))

-- | The splitmix64 finalizer.
mix :: Word64 -> Word64
mix z0 = z3
  where
    z1 = (z0 `xor` (z0 `shiftR` 30)) * 0xbf58476d1ce4e5b9
    z2 = (z1 `xor` (z1 `shiftR` 27)) * 0x94d049bb133111eb
    z3 = z2 `xor` (z2 `shiftR` 31)

hashString :: String -> Word64
hashString = foldl (\h c -> combine h (fromIntegral (fromEnum c))) 6

-- | 'App', folded when every argument is constant, the op is pure and the
-- result is finite: neither backend can write @Infinity@ or @NaN@ as a number.
-- The identities @x + 0@, @x - 0@, @x * 1@ and @x / 1@ fold to @x@.
app :: Op -> [Term] -> Term
app op ts = maybe (identity op ts) Const (mapM constOf ts >>= fold op >>= finite)
  where
    constOf (Const c) = Just c
    constOf _ = Nothing

-- | Neither backend can write another number.
finite :: Double -> Maybe Double
finite c = if isNaN c || isInfinite c then Nothing else Just c

-- | The front ends' error for a constant that is not 'finite'.
notFinite :: String
notFinite = "a constant is infinite or not a number"

-- | @x + 0@ is @+0@ where @x@ is @-0@; that sign is the only change.
-- @x * 0@ stays: it is not 0 where @x@ is infinite or NaN.
identity :: Op -> [Term] -> Term
identity op ts = case (op, ts) of
  (Add, [x, Const 0]) -> x
  (Add, [Const 0, x]) -> x
  (Sub, [x, Const 0]) -> x
  (Mul, [x, Const 1]) -> x
  (Mul, [Const 1, x]) -> x
  (Div, [x, Const 1]) -> x
  _ -> mkApp op ts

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
  (Exp, [a]) -> Just (exp a)
  (Log, [a]) | a > 0 -> Just (log a)
  (Sin, [a]) -> Just (sin a)
  (Cos, [a]) -> Just (cos a)
  (Tan, [a]) -> Just (tan a)
  (Pow, [a, b]) -> Just (a ** b) -- not finite: left to the backends, which give 0
  (Floor, [a]) -> Just (fromInteger (floor a))
  (Gt, [a, b]) -> Just (if a > b then 1 else 0)
  (Lt, [a, b]) -> Just (if a < b then 1 else 0)
  (Equal, [a, b]) -> Just (if a == b then 1 else 0)
  (Neq, [a, b]) -> Just (if a /= b then 1 else 0)
  (Switch, [c, a, b]) -> Just (if c /= 0 then a else b)
  _ -> Nothing -- oscillators, noise, division by zero

-- | Loops through delays of @ds@ samples, each at least 1. @f@ gets each
-- loop's delayed value, and returns their next values, one per delay, and
-- the results.
recTerms :: [Int] -> ([Term] -> ([Term], [Term])) -> [Term]
recTerms ds f = map (mkRec n (zip ds nexts)) outs
  where
    -- Circular: n is one above every loop inside, and finding those never
    -- reads n (Axelsson and Claessen, "Using circular programs for
    -- higher-order syntax", ICFP 2013). recTop reads no hash.
    (nexts, outs) = f [Hist (n + i) | (i, _) <- zip [0 ..] ds]
    n = 1 + maximum (0 : map recTop (nexts ++ outs))

hasLoop :: Term -> Bool
hasLoop t = case t of
  App m _ _ -> mLoop m
  Rec {} -> True
  _ -> False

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

-- | A state monad; base has none.
newtype St s a = St (s -> (a, s))

instance Functor (St s) where
  fmap f (St g) = St (\s -> let (a, s') = g s in (f a, s'))

instance Applicative (St s) where
  pure a = St (\s -> (a, s))
  cf <*> ca = cf >>= \f -> fmap f ca

instance Monad (St s) where
  St g >>= k = St (\s -> let (a, s') = g s; St h = k a in h s')

runSt :: St s a -> s -> (a, s)
runSt (St g) = g

getsC :: (s -> a) -> St s a
getsC f = St (\s -> (f s, s))

modifyC :: (s -> s) -> St s ()
modifyC f = St (\s -> ((), f s))

-- | A map from keys with a 'Word64' hash: a binary tree on the hash, with
-- the exact keys in each bucket. The hashes are effectively random, so the
-- expected depth is O(log n) with no balancing. base has no Data.Map.
data HMap k v = Tip | Bin Word64 [(k, v)] (HMap k v) (HMap k v)

lookupH :: Eq k => Word64 -> k -> HMap k v -> Maybe v
lookupH h k m = case m of
  Tip -> Nothing
  Bin h' kvs l r
    | h < h' -> lookupH h k l
    | h > h' -> lookupH h k r
    | otherwise -> lookup k kvs

insertH :: Word64 -> k -> v -> HMap k v -> HMap k v
insertH h k v m = case m of
  Tip -> Bin h [(k, v)] Tip Tip
  Bin h' kvs l r
    | h < h' -> Bin h' kvs (insertH h k v l) r
    | h > h' -> Bin h' kvs l (insertH h k v r)
    | otherwise -> Bin h' ((k, v) : kvs) l r

-- | An 'HMap' on node ids. 'fromListI' keeps the first of equal keys, as 'lookup' does.
lookupI :: Int -> HMap Int v -> Maybe v
lookupI i = lookupH (mix (fromIntegral i)) i

insertI :: Int -> v -> HMap Int v -> HMap Int v
insertI i = insertH (mix (fromIntegral i)) i

fromListI :: [(Int, v)] -> HMap Int v
fromListI = foldr (uncurry insertI) Tip

data CS = CS
  { csNodes :: HMap GNode Int
  , csCount :: Int
  , csSeen :: HMap [(Int, Int)] Int -- (env, term hash) to node
  , csOrder :: [(Int, GNode)] -- newest first
  , csLoops :: [LoopVar]
  , csNextLoop :: Int
  , csGroups :: HMap [(Int, Int)] [Int] -- (env, loops hash) to loop variables
  }

-- | Merge equal subterms and name loop variables. Each distinct subterm is
-- walked once per loop environment.
compile :: [Term] -> Graph
compile roots = Graph (reverse (csOrder st)) (reverse (csLoops st)) outs
  where
    (outs, st) = runSt (mapM (go []) roots) (CS Tip 0 Tip [] [] 1 Tip)
    -- env: loop number to loop variable, sorted, so equal envs compare equal
    go :: [(Int, Int)] -> Term -> St CS Int
    go env t = case t of
      Const c -> intern (GConst c)
      Input i -> intern (GInput i)
      Hist n -> intern (GHist (fromMaybe (error ("Hs2Max.Lite.Expr.compile: unbound loop " ++ show n)) (lookup n env)))
      App _ op ts -> once env t (mapM (go env) ts >>= intern . GApp op)
      Rec _ n ls out -> once env t $ do
        hs <- loops env n ls
        go (bind n hs env) out
    -- lowerGen's loops can reuse an outer number: the inner one shadows it
    bind n hs env = foldr insert (filter (\(k, _) -> k < n || k >= n + length hs) env) (zip [n ..] hs)
    -- The loop variables of a group, made once for all its outputs.
    loops env n ls = do
      let h = hashLoops n ls
      known <- getsC (lookupH h env . csGroups)
      case known of
        Just hs -> pure hs
        Nothing -> do
          h0 <- getsC csNextLoop
          let hs = zipWith const [h0 ..] ls
          modifyC (\s -> s {csNextLoop = h0 + length ls, csGroups = insertH h env hs (csGroups s)})
          vs <- mapM (go (bind n hs env) . snd) ls
          modifyC (\s -> s {csLoops = reverse (zipWith3 LoopVar hs (map fst ls) vs) ++ csLoops s})
          pure hs
    once env t act = do
      let h = hashOf t
      seen <- getsC (lookupH h env . csSeen)
      case seen of
        Just i -> pure i
        Nothing -> do
          i <- act
          modifyC (\s -> s {csSeen = insertH h env i (csSeen s)})
          pure i
    intern g = do
      let h = hashNode g
      seen <- getsC (lookupH h g . csNodes)
      case seen of
        Just i -> pure i
        Nothing -> do
          i <- getsC csCount
          modifyC (\s -> s {csNodes = insertH h g i (csNodes s), csCount = i + 1, csOrder = (i, g) : csOrder s})
          pure i

hashNode :: GNode -> Word64
hashNode g = case g of
  GConst c -> hashOf (Const c)
  GInput i -> hashOf (Input i)
  GHist h -> combine 7 (fromIntegral h)
  GApp op is -> foldl combine (combine 8 (hashString (show op))) (map fromIntegral is)

-- * gen~

-- | Rewrite operations whose gen operator differs from MSP (measured by
-- @make probe@): gen @phasor@ runs a sample ahead of @phasor~@, and gen
-- @sqrt@ of a negative is NaN where @sqrt~@ gives 0. Expand @biquad@ and
-- @slide@, which have no single gen operator, into loops. Each distinct
-- subterm is lowered once, so the outputs keep their sharing.
lowerGen :: [Term] -> [Term]
lowerGen = rewrite $ \op ts -> case (op, ts) of
  (Phasor, [f]) -> mkApp (Delay 1) [mkApp Phasor [f]]
  (Sqrt, [x]) -> mkApp Sqrt [mkApp Max [x, Const 0]]
  (Biquad, _) -> biquadLoop ts
  (Slide, _) -> slideLoop ts
  _ -> mkApp op ts

-- | Rewrite operations MSP has no object for:
--
-- * 'Switch' is @selector~ 2@: control 1 passes @a@, 2 passes @b@. A
--   comparison is already 0 or 1, so it needs no @!=~ 0@.
-- * 'Exp' is a power of e.
-- * 'Floor' is @trunc~@, less 1 where that rounded up.
-- * 'SampleRate' is the samples in 1000 ms.
lowerMSP :: [Term] -> [Term]
lowerMSP = rewrite $ \op ts -> case (op, ts) of
  (Switch, [c, a, b]) -> mkApp Selector [mkApp Sub [Const 2, bool c], a, b]
  (Exp, [x]) -> mkApp Pow [Const (exp 1), x]
  (Floor, [x]) -> let t = mkApp Trunc [x] in mkApp Sub [t, mkApp Lt [x, t]]
  (SampleRate, []) -> mkApp MsToSamps [Const 1000]
  _ -> mkApp op ts
  where
    bool c = case c of
      App _ o _ | o `elem` [Gt, Lt, Equal, Neq] -> c
      _ -> mkApp Neq [c, Const 0]

-- | Rebuild every 'App' bottom-up with @f@, given its rewritten arguments.
-- Each distinct subterm is rewritten once, so the result keeps its sharing.
rewrite :: (Op -> [Term] -> Term) -> [Term] -> [Term]
rewrite f roots = fst (runSt (mapM go roots) Tip)
  where
    go :: Term -> St (HMap () Term) Term
    go t = case t of
      App _ op ts -> once (f op <$> mapM go ts)
      Rec _ n ls out -> once (mkRec n <$> mapM (\(d, b) -> (,) d <$> go b) ls <*> go out)
      _ -> pure t
      where
        once act = do
          seen <- getsC (lookupH (hashOf t) ())
          case seen of
            Just t' -> pure t'
            Nothing -> do
              t' <- act
              modifyC (insertH (hashOf t) () t')
              pure t'

-- | @biquad~@ as a History loop, in the simulator's order of operations.
biquadLoop :: [Term] -> Term
biquadLoop ts@[x, a0, a1, a2, b1, b2] = loop1 n (sub' (sub' (add (add (mul a0 x) (mul a1 (dly 1 x))) (mul a2 (dly 2 x))) (mul b1 y)) (mul b2 (dly 1 y)))
  where
    n = freshLoop ts
    y = Hist n
    add a b = app Add [a, b]
    sub' a b = app Sub [a, b]
    mul a b = app Mul [a, b]
    dly d u = app (Delay d) [u]
biquadLoop ts = error ("Hs2Max.Lite.Expr.biquadLoop: bad arity " ++ show (length ts))

-- | @slide~@ as a History loop: @y + d / max(switch(gt(d, 0), up, down), 1)@.
-- It selects one slide value; summing a term per branch let a NaN in the
-- unused one reach the output.
slideLoop :: [Term] -> Term
slideLoop ts@[x, up, down] = loop1 n (app Add [y, app Div [d, app Max [app Switch [app Gt [d, Const 0], up, down], Const 1]]])
  where
    n = freshLoop ts
    y = Hist n
    d = app Sub [x, y]
slideLoop ts = error ("Hs2Max.Lite.Expr.slideLoop: bad arity " ++ show (length ts))

loop1 :: Int -> Term -> Term
loop1 n b = mkRec n [(1, b)] b

-- | A loop id that neither shadows a loop variable the terms read nor
-- collides with a loop inside them.
freshLoop :: [Term] -> Int
freshLoop = (1 +) . maximum . (0 :) . map idTop

-- | GenExpr for a gen codebox, reading @in1..inN@ and writing @out1..@.
genCode :: Int -> Graph -> String
genCode nIn (Graph nodes loops outs) =
  unlines $
    [loopDecl lv | lv <- loops]
      ++ ["Delay d" ++ show i ++ "(" ++ show (n + 1) ++ ");" | (i, GApp (Delay n) _) <- nodes]
      ++ concat [stmt i g | (i, g) <- nodes]
      ++ [loopWrite lv | lv <- loops]
      ++ ["out" ++ show k ++ " = " ++ ref v ++ ";" | (k, v) <- zip [1 :: Int ..] outs]
      -- an inlet's count comes from the code, so name every input
      ++ ["unused_in" ++ show k ++ " = in" ++ show k ++ ";" | k <- [1 .. nIn], k `notElem` used]
  where
    used = [k | (_, GInput k) <- nodes]
    table = fromListI nodes
    node i = fromMaybe (error ("Hs2Max.Lite.Expr.genCode: no node " ++ show i)) (lookupI i table)
    loopTable = fromListI [(lvId lv, lv) | lv <- loops]
    loopOf h = fromMaybe (error ("Hs2Max.Lite.Expr.genCode: no loop " ++ show h)) (lookupI h loopTable)
    -- a one-sample loop is a History; a longer one a Delay read before write
    loopDecl (LoopVar h 1 _) = "History h" ++ show h ++ ";"
    loopDecl (LoopVar h d _) = "Delay h" ++ show h ++ "(" ++ show (d + 1) ++ ");"
    loopWrite (LoopVar h 1 v) = "h" ++ show h ++ " = " ++ ref v ++ ";"
    loopWrite (LoopVar h _ v) = "h" ++ show h ++ ".write(" ++ ref v ++ ");"
    -- a History used after the loop writes, which would change it: copied first
    copied i h = lvDelay (loopOf h) == 1 && i `elem` (outs ++ map lvValue loops)
    stmt i g = case g of
      GHist h | copied i h -> [var i ++ " = h" ++ show h ++ ";"]
      GApp SampleRate _ -> []
      GApp (Delay n) [x] ->
        ["d" ++ show i ++ ".write(" ++ ref x ++ ");", var i ++ " = d" ++ show i ++ ".read(" ++ show n ++ ");"]
      GApp _ _ -> [var i ++ " = " ++ rhs g ++ ";"]
      _ -> []
    var i = "v" ++ show i
    ref i = case node i of
      GConst c -> num c
      GInput k -> "in" ++ show k
      GHist h -> case lvDelay (loopOf h) of
        1 -> if copied i h then var i else "h" ++ show h
        d -> "h" ++ show h ++ ".read(" ++ show d ++ ")"
      GApp SampleRate _ -> "samplerate"
      GApp _ _ -> var i
    rhs g = case g of
      GApp op args -> case (op, map ref args) of
        (Add, [a, b]) -> a ++ " + " ++ b
        (Sub, [a, b]) -> a ++ " - " ++ b
        (Mul, [a, b]) -> a ++ " * " ++ b
        (Div, [a, b]) -> a ++ " / " ++ b
        (Noise _, []) -> "noise()"
        (_, as) -> genName op ++ "(" ++ intercalate ", " as ++ ")"
      _ -> error ("Hs2Max.Lite.Expr.genCode: not an op: " ++ show g)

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
  Lt -> "lt"
  Equal -> "eq"
  Neq -> "neq"
  Switch -> "switch"
  Exp -> "exp"
  Log -> "ln"
  Sin -> "sin"
  Cos -> "cos"
  Tan -> "tan"
  Pow -> "pow"
  Floor -> "floor"
  _ -> error ("Hs2Max.Lite.Expr.genName: no gen function for " ++ show op)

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
  built <- go inlets Tip nodes
  outlets <- mapM (const (opOutlet ops)) outs
  sigs <- constSources ops constOf built outs
  sequence_ [opLine ops (at sigs v, 0) (o, 0) | (o, v) <- zip outlets outs]
  where
    table = fromListI nodes
    constOf i = case lookupI i table of
      Just (GConst c) -> Just c
      _ -> Nothing
    -- box for each op node, in dependency order
    go _ acc [] = pure acc
    go inlets acc ((i, g) : rest) = case g of
      GInput k -> go inlets (insertI i (inlets !! (k - 1)) acc) rest
      GConst _ -> go inlets acc rest
      GHist _ -> error "Hs2Max.Lite.Expr.mspBody: loop in an MSP graph"
      GApp op args -> do
        let (name, as, wires) = mspPlan op [(j, constOf j) | j <- args]
        b <- opBox ops name as
        let acc' = insertI i b acc
        srcs <- constSources ops constOf acc' (map fst wires)
        sequence_ [opLine ops (at srcs j, 0) (b, inlet) | (j, inlet) <- wires]
        go inlets acc' rest

at :: HMap Int b -> Int -> b
at m j = fromMaybe (error ("Hs2Max.Lite.Expr: node " ++ show j ++ " has no box")) (lookupI j m)

-- | Sources for nodes, adding a @sig~@ box for each constant among them.
constSources :: Monad m => MspOps m b -> (Int -> Maybe Double) -> HMap Int b -> [Int] -> m (HMap Int b)
constSources ops constOf acc0 = foldr step (pure acc0)
  where
    step j macc = do
      acc <- macc
      case (lookupI j acc, constOf j) of
        (Just _, _) -> pure acc
        (Nothing, Just c) -> (\b -> insertI j b acc) <$> opBox ops "sig~" [c]
        (Nothing, Nothing) -> error "Hs2Max.Lite.Expr.mspBody: node used before it was built"

-- | Object name, arguments, and which node feeds which inlet. A constant
-- operand becomes an argument where the object takes one.
mspPlan :: Op -> [(Int, Maybe Double)] -> (String, [Double], [(Int, Int)])
mspPlan op args = case (op, args) of
  (Noise _, []) -> ("noise~", [], [])
  (Delay n, [(x, _)]) -> ("delay~", [fromIntegral n, fromIntegral n], [(x, 0)])
  (Biquad, (x, _) : cs) -> withParams "biquad~" 0 x cs
  (Slide, (x, _) : cs) -> withParams "slide~" 1 x cs
  (Selector, (k, _) : ins) -> ("selector~", [fromIntegral (length ins)], (k, 0) : zip (map fst ins) [1 ..])
  (_, [(_, Just c)]) | op `elem` [Cycle, Phasor] -> (oscName, [c], [])
  (_, [(x, _)]) -> (unaryName, [], [(x, 0)])
  (Clip, [(x, _), lo, hi]) ->
    ("clip~", [fromMaybe 0 (snd lo), fromMaybe 1 (snd hi)], (x, 0) : [(j, k) | ((j, Nothing), k) <- [(lo, 1), (hi, 2)]])
  -- the exponent is at the left inlet; the base is at the right or the argument
  (Pow, [(a, c), (b, _)]) -> ("pow~", maybe [] pure c, (b, 0) : [(a, 1) | Nothing <- [c]])
  (_, [(a, _), (_, Just c)]) -> (binName, [c], [(a, 0)])
  (_, [(_, Just c), (b, _)])
    | op `elem` [Add, Mul, Min, Max, Equal, Neq] -> (binName, [c], [(b, 0)])
    | otherwise -> (revName, [c], [(b, 0)])
  (_, [(a, _), (b, _)]) -> (binName, [], [(a, 0), (b, 1)])
  _ -> error ("Hs2Max.Lite.Expr.mspPlan: bad arity for " ++ show op)
  where
    oscName = if op == Cycle then "cycle~" else "phasor~"
    unaryName = case op of
      Cycle -> "cycle~"
      Phasor -> "phasor~"
      Tanh -> "tanh~"
      Mtof -> "mtof~"
      Abs -> "abs~"
      Sqrt -> "sqrt~"
      Log -> "log~"
      Sin -> "sinx~"
      Cos -> "cosx~"
      Tan -> "tanx~"
      Trunc -> "trunc~"
      MsToSamps -> "mstosamps~"
      _ -> error ("Hs2Max.Lite.Expr.mspPlan: not unary: " ++ show op)
    binName = case op of
      Add -> "+~"
      Sub -> "-~"
      Mul -> "*~"
      Div -> "/~"
      Min -> "minimum~"
      Max -> "maximum~"
      Gt -> ">~"
      Lt -> "<~"
      Equal -> "==~"
      Neq -> "!=~"
      _ -> error ("Hs2Max.Lite.Expr.mspPlan: not binary: " ++ show op)
    -- constant on the left: c - x, c / x, c > x as x < c
    revName = case op of
      Sub -> "!-~"
      Gt -> "<~"
      Lt -> ">~"
      _ -> "!/~"
    -- constants as arguments (dflt under a cord); signals to inlets 1..
    withParams name dflt x cs = (name, [fromMaybe dflt c | (_, c) <- cs], (x, 0) : [(j, k) | ((j, Nothing), k) <- zip cs [1 ..]])

-- | Inlets and outlets of an MSP object whose port count follows its
-- arguments; the generated signatures give the rest.
mspPorts :: String -> [Double] -> Maybe (Int, Int)
mspPorts name args = case (name, args) of
  ("selector~", n : _) -> Just (round n + 1, 1)
  _ -> Nothing

-- | @440@ rather than @440.0@.
num :: Double -> String
num c
  | c == fromInteger r && abs c < 1e15 = show r
  | otherwise = showFFloat Nothing c ""
  where
    r = round c :: Integer
