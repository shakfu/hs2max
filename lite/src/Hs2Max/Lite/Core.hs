{-# LANGUAGE RankNTypes #-}

-- | Boxes, cords and the patch monad of "Hs2Max.Lite", plus the internals
-- its other modules build on. Import "Hs2Max.Lite" instead.
module Hs2Max.Lite.Core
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
  , writePatch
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
    -- * For other lite modules
  , St
  , runPatch
  , addError
  , addBox
  , addLine
  , mkNode
  , inletBox
  , outletBox
  , subpatcherBox
  , boxWidthFor
  , strs
  ) where

import Data.List (foldl', groupBy, sortOn)
import Data.String (IsString (..))
import Hs2Max.Lite.Json
import Numeric (showFFloat)
import System.Exit (exitFailure)
import System.IO (hPutStrLn, stderr)

-- | Message kinds, after py2max's @porttypes@. 'MAny' means unknown.
data Msg = Signal | Bang | MInt | MFloat | MList | MAny
  deriving (Eq, Ord, Show, Enum, Bounded)

-- | A box's port model: name, the kinds each inlet rejects, the kind each
-- outlet emits.
data Spec = Spec {specName :: String, specIns :: [[Msg]], specOuts :: [Msg]}
  deriving (Eq, Show)

-- | A box in patcher @s@.
data Node s = Node Int Spec

nodeSpec :: Node s -> Spec
nodeSpec (Node _ sp) = sp

-- | Outlet @i@ of a box.
data Out s = Out (Node s) Int

-- | Inlet @i@ of a box.
data In s = In (Node s) Int

-- | @out 1 osc@.
out :: Int -> Node s -> Out s
out i n = Out n i

-- | @inl 1 dac@.
inl :: Int -> Node s -> In s
inl i n = In n i

-- | A cord's start: an 'Out', or a 'Node' for its outlet 0.
class Source p where
  source :: p s -> (Node s, Int)

instance Source Node where
  source n = (n, 0)

instance Source Out where
  source (Out n i) = (n, i)

-- | A cord's end: an 'In', or a 'Node' for its inlet 0.
class Sink p where
  sink :: p s -> (Node s, Int)

instance Sink Node where
  sink n = (n, 0)

instance Sink In where
  sink (In n i) = (n, i)

-- | Connect an outlet to an inlet. A bad cord is recorded, and 'build'
-- reports it.
(~>) :: (Source a, Sink b) => a s -> b s -> Patch s ()
a ~> b = connect (source a) (sink b)

infixl 1 ~>

-- | Pipeline: run the left side, add the right box, wire outlet 0 to inlet 0.
-- @metro [250] >- random [12] >- mtof []@
(>-) :: Source a => Patch s (a s) -> Patch s (Node s) -> Patch s (Node s)
ma >- mk = do
  a <- ma
  n <- mk
  a ~> n
  pure n

infixl 1 >-

connect :: (Node s, Int) -> (Node s, Int) -> Patch s ()
connect (Node sid ss, si) (Node did ds, di) =
  maybe (addLine (sid, si) (did, di)) addError (cordError ss si ds di)

-- | Why a cord is invalid, worded as hs2max's type errors.
cordError :: Spec -> Int -> Spec -> Int -> Maybe String
cordError (Spec sn _ outs) si (Spec dn ins _) di
  | si < 0 || si >= length outs = Just (sn ++ " has no outlet " ++ show si ++ " (it has " ++ show (length outs) ++ ")")
  | di < 0 || di >= length ins = Just (dn ++ " has no inlet " ++ show di ++ " (it has " ++ show (length ins) ++ ")")
  | k `elem` (ins !! di) =
      Just ("Cannot connect " ++ sn ++ " outlet " ++ show si ++ " (" ++ show k ++ ") to "
              ++ dn ++ " inlet " ++ show di ++ ": it rejects " ++ show k)
  | otherwise = Nothing
  where
    k = outs !! si

-- * The patch monad

data Box = Box
  { boxId :: Int
  , boxClass :: String
  , boxIns :: Int
  , boxOuts :: Int
  , boxX, boxY, boxW, boxH :: Double
  , boxText :: Maybe String
  , boxAttrs :: [Attr]
  }

-- | Source, destination, order.
data Line = Line (Int, Int) (Int, Int)

data St = St
  { stNext :: Int
  , stBoxes :: [Box] -- newest first
  , stLines :: [Line] -- newest first
  , stSlot :: (Int, Int)
  , stErrors :: [String] -- newest first
  }

-- | Builds one patcher, named by @s@.
newtype Patch s a = Patch (St -> (a, St))

instance Functor (Patch s) where
  fmap f (Patch g) = Patch (\st -> let (a, st') = g st in (f a, st'))

instance Applicative (Patch s) where
  pure a = Patch (\st -> (a, st))
  pf <*> pa = pf >>= \f -> fmap f pa

instance Monad (Patch s) where
  Patch g >>= k = Patch (\st -> let (a, st') = g st; Patch h = k a in h st')

modify :: (St -> St) -> Patch s ()
modify f = Patch (\st -> ((), f st))

runPatch :: Patch s a -> (a, St)
runPatch (Patch g) = g (St 1 [] [] (0, 0) [])

addError :: String -> Patch s ()
addError e = modify (\st -> st {stErrors = e : stErrors st})

-- | Add a box at the next slot of py2max's grid; ports take no slot.
addBox :: String -> Int -> Int -> (Double, Double) -> Maybe String -> [Attr] -> Patch s Int
addBox cls nIn nOut (w, h) txt attrs = Patch $ \st ->
  let bid = stNext st
      ((x, y), slot')
        | cls `elem` ["inlet", "outlet"] = ((0, 0), stSlot st)
        | otherwise = gridPos 640 66 (stSlot st)
      box = Box bid cls nIn nOut x y w h txt attrs
   in (bid, st {stNext = bid + 1, stBoxes = box : stBoxes st, stSlot = slot'})

addLine :: (Int, Int) -> (Int, Int) -> Patch s ()
addLine src dst = modify (\st -> st {stLines = Line src dst : stLines st})

-- | Each cord's @order@: its index among the cords between the same two
-- boxes, oldest first. Max fans such cords apart by it.
lineOrders :: [Line] -> [Int]
lineOrders ls = map snd (sortOn fst numbered)
  where
    tagged = sortOn fst [((s, d), i) | (i, Line (s, _) (d, _)) <- zip [0 :: Int ..] ls]
    numbered = concat [zip (map snd g) [0 ..] | g <- groupBy (\a b -> fst a == fst b) tagged]

-- * Building

-- | A .maxpat document.
newtype MaxPat = MaxPat Json

-- | Every bad cord and argument, in the order made, or the patch.
build :: (forall s. Patch s ()) -> Either [String] MaxPat
build p = case runPatch p of
  ((), st)
    | null (stErrors st) -> Right (MaxPat (JObj [("patcher", patcherJson st)]))
    | otherwise -> Left (reverse (stErrors st))

writeMaxPat :: FilePath -> MaxPat -> IO ()
writeMaxPat path (MaxPat j) = writeFile path (encode j)

-- | Write the patch to @path@, or print its errors to stderr and exit 1.
writePatch :: FilePath -> (forall s. Patch s ()) -> IO ()
writePatch path p = either (\es -> mapM_ (hPutStrLn stderr) es >> exitFailure) (writeMaxPat path) (build p)

-- | A constructor's port model, read by running it with no arguments.
specOf :: (forall s. [a] -> Patch s (Node s)) -> Spec
specOf mk = nodeSpec (fst (runPatch (mk [])))

-- | An object argument. Numeric and string literals convert to it, so
-- @cycle_ [440]@ and @print ["out"]@ work. Arithmetic on 'Atom' is an error.
data Atom = AInt Integer | AFloat Double | ASym String
  deriving (Eq, Show)

instance Num Atom where
  fromInteger = AInt
  negate (AInt n) = AInt (negate n)
  negate (AFloat d) = AFloat (negate d)
  negate _ = noArith
  _ + _ = noArith
  _ * _ = noArith
  abs _ = noArith
  signum _ = noArith

instance Fractional Atom where
  fromRational = AFloat . fromRational
  _ / _ = noArith

instance IsString Atom where
  fromString = ASym

noArith :: a
noArith = error "Hs2Max.Lite.Atom: arithmetic is not supported; Num exists for literals"

atomText :: Atom -> String
atomText (AInt n) = show n
atomText (AFloat d) = showFFloat Nothing d ""
atomText (ASym t)
  | null t || ' ' `elem` t = "\"" ++ escaped ++ "\""
  | otherwise = escaped
  where
    -- Max reads , and ; as separators and " as quoting. $ stays: $1 and #0
    -- in arguments are meant for Max.
    escaped = concatMap (\c -> if c `elem` "\\\",;" then ['\\', c] else [c]) t

-- | A box attribute, such as @("fontsize", 14)@.
type Attr = (String, Json)

-- | An object box. Generated constructors in "Hs2Max.Lite.Objects" call this.
obj :: String -> [[Msg]] -> [Msg] -> [String] -> [Atom] -> Patch s (Node s)
obj name ins outs otype args = newObj (Spec name ins outs) otype (map atomText args)

newObj :: Spec -> [String] -> [String] -> Patch s (Node s)
newObj sp otype args = do
  let txt = unwords (specName sp : args)
      nIn = length (specIns sp)
      nOut = length (specOuts sp)
  b <- addBox "newobj" nIn nOut (boxWidthFor 12 (max nIn nOut) txt, 22) (Just txt) [("outlettype", strs otype)]
  pure (Node b sp)

-- | A UI box (@toggle@, @gain~@, ...). It takes attributes, not arguments.
ui :: String -> (Double, Double) -> [[Msg]] -> [Msg] -> [String] -> [Attr] -> Patch s (Node s)
ui name size ins outs otype attrs = do
  b <- addBox name (length ins) (length outs) size Nothing (merge attrs [("outlettype", strs otype)])
  pure (Node b (Spec name ins outs))

message :: String -> Patch s (Node s)
message t = do
  b <- addBox "message" 2 1 (boxWidthFor 12 2 t, 22) (Just t) [("outlettype", strs [""])]
  pure (Node b (Spec "message" [[], []] [MAny]))

-- | A comment. Max saves it with one inlet and no outlets.
comment :: String -> Patch s ()
comment t = () <$ addBox "comment" 1 0 (66, 22) (Just t) []

-- | An object with stated port counts and no checks: @raw 2 1 "myext 1 2"@.
-- The text is written as given, unescaped.
raw :: Int -> Int -> String -> Patch s (Node s)
raw nIn nOut txt = case words txt of
  [] -> addError "raw: empty object text" >> newObj (Spec "raw" [] []) [] []
  name : rest -> newObj (Spec name (replicate nIn []) (replicate nOut MAny)) (replicate nOut "") rest

-- | Set box attributes such as @fontsize@ or @bgcolor@.
props :: Node s -> [Attr] -> Patch s ()
props (Node bid _) ps = modify $ \st ->
  st {stBoxes = [if boxId b == bid then b {boxAttrs = merge ps (boxAttrs b)} else b | b <- stBoxes st]}

-- * Subpatchers

-- | A @[p name]@ subpatcher with inlets of the given kinds. The body gets
-- the inner inlets and returns the outlets to export. Its patcher has its
-- own scope, so outer boxes are out of reach.
-- @subpatcher "fx" [Signal] (\\[i] -> do { g <- times_ [0.5]; i ~> g; pure [out 0 g] })@
subpatcher :: String -> [Msg] -> (forall t. [Out t] -> Patch t [Out t]) -> Patch s (Node s)
subpatcher name kinds body = subpatcherBox (Spec name (map inletRejection kinds) outKinds) inner
  where
    (outKinds, inner) = runPatch $ do
      ins <- mapM inletOut kinds
      exps <- body ins
      mapM exportOut exps
    inletOut k = do
      b <- inletBox
      pure (Out (Node b (Spec "inlet" [] [k])) 0)
    exportOut o@(Out (Node _ sp) i) = do
      b <- outletBox
      o ~> Node b (Spec "outlet" [[]] [])
      pure (if i >= 0 && i < length (specOuts sp) then specOuts sp !! i else MAny)

-- | A @[p name]@ box holding a built patcher; its errors become the outer
-- patcher's, prefixed with the box text.
subpatcherBox :: Spec -> St -> Patch s (Node s)
subpatcherBox sp inner = do
  mapM_ (\e -> addError (txt ++ ": " ++ e)) (reverse (stErrors inner))
  b <- addBox "newobj" nIn nOut (boxWidthFor 12 (max nIn nOut) txt, 22) (Just txt)
    [("outlettype", strs (replicate nOut "")), ("patcher", patcherJson inner)]
  pure (Node b sp)
  where
    txt = "p " ++ specName sp
    nIn = length (specIns sp)
    nOut = length (specOuts sp)

-- | An @inlet@ or @outlet@ box inside a subpatcher.
inletBox, outletBox :: Patch t Int
inletBox = addBox "inlet" 0 1 (30, 30) Nothing [("outlettype", strs [""])]
outletBox = addBox "outlet" 1 0 (30, 30) Nothing []

-- | A handle for box @b@. The spec must describe the box's real ports.
mkNode :: Int -> Spec -> Node s
mkNode = Node

-- | What an outer inlet rejects, given its declared kind. A signal inlet
-- also takes numbers, which MSP reads as a constant signal.
inletRejection :: Msg -> [Msg]
inletRejection Signal = [Bang, MList]
inletRejection MAny = []
inletRejection k = filter (/= k) [Signal, Bang, MInt, MFloat, MList]

-- * Objects whose ports follow their arguments

-- | A @trigger@ argument: @b i f l s a@.
data Trig = TBang | TInt | TFloat | TList | TSym | TAny
  deriving (Eq, Show)

trigger :: [Trig] -> Patch s (Node s)
trigger ts = variadic "trigger" ts $
  newObj (Spec "trigger" [[]] (map trigKind ts)) (map (const "") ts) (map trigText ts)
  where
    trigKind t = case t of
      TBang -> Bang
      TInt -> MInt
      TFloat -> MFloat
      TList -> MList
      _ -> MAny
    trigText t = case t of
      TBang -> "b"
      TInt -> "i"
      TFloat -> "f"
      TList -> "l"
      TSym -> "s"
      TAny -> "a"

pack :: [Atom] -> Patch s (Node s)
pack as = variadic "pack" as $ newObj (Spec "pack" (map (const []) as) [MList]) [""] (map atomText as)

-- | One outlet per argument, emitting its kind.
unpack :: [Atom] -> Patch s (Node s)
unpack as = variadic "unpack" as $
  newObj (Spec "unpack" [[]] (map atomKind as)) (map (const "") as) (map atomText as)
  where
    atomKind a = case a of
      AInt _ -> MInt
      AFloat _ -> MFloat
      ASym _ -> MAny

-- | One outlet per match plus one for the rest; a right inlet per match.
route :: [Atom] -> Patch s (Node s)
route as = variadic "route" as $
  newObj (Spec "route" (replicate (n + 1) []) (replicate (n + 1) MAny)) (replicate (n + 1) "") (map atomText as)
  where
    n = length as

-- | A bang per match, then the rest.
select :: [Atom] -> Patch s (Node s)
select as = variadic "select" as $
  newObj (Spec "select" (replicate (n + 1) []) (replicate n Bang ++ [MAny])) (replicate n "bang" ++ [""]) (map atomText as)
  where
    n = length as

-- | @gate n@: a control inlet, a data inlet and @n@ outlets.
gate :: Int -> Patch s (Node s)
gate n = do
  if n < 1 then addError ("gate needs at least 1 outlet, got " ++ show n) else pure ()
  newObj (Spec "gate" [[], []] (replicate n MAny)) (replicate n "") [show n]

dac :: [Int] -> Patch s (Node s)
dac chans = variadic "dac~" chans $ newObj (Spec "dac~" (map (const []) chans) []) [] (map show chans)

adc :: [Int] -> Patch s (Node s)
adc chans = variadic "adc~" chans $
  newObj (Spec "adc~" [[]] (map (const Signal) chans)) (map (const "signal") chans) (map show chans)

-- | Record an error for an empty argument list, then build the box anyway.
variadic :: String -> [a] -> Patch s (Node s) -> Patch s (Node s)
variadic name [] mk = addError (name ++ " needs at least one argument") >> mk
variadic _ _ mk = mk

-- * Layout, after py2max

-- | Advance widths in 1/1000 em from the Helvetica AFM (Arial matches it).
-- Unlisted characters count as 556. Copied from "Hs2Max.Layout".
glyphWidths :: [(Char, Int)]
glyphWidths =
  zip ['a' .. 'z'] [556, 556, 500, 556, 556, 278, 556, 556, 222, 222, 500, 222, 833, 556, 556, 556, 556, 333, 500, 278, 556, 500, 722, 500, 500, 500]
    ++ zip ['A' .. 'Z'] [667, 667, 722, 722, 667, 611, 778, 722, 278, 500, 667, 556, 833, 722, 778, 667, 778, 722, 667, 611, 722, 667, 944, 667, 667, 611]
    ++ zip
      " !\"%&'()*+,-./:;<=>@[\\]^`{|}~"
      [278, 278, 355, 889, 667, 191, 333, 333, 389, 584, 278, 333, 278, 278, 278, 278, 584, 584, 584, 1015, 278, 278, 278, 469, 333, 334, 260, 334, 584]

textWidth :: Double -> String -> Double
textWidth fontsize t =
  fromIntegral (foldl' (\acc c -> acc + maybe 556 id (lookup c glyphWidths)) 0 t) * fontsize / 1000

-- | Text plus 10.6 px, at least 15 px per port and 28 px overall.
boxWidthFor :: Double -> Int -> String -> Double
boxWidthFor fontsize ports t = roundTo1 (maximum [longest + 10.6, 15 * fromIntegral ports, 28])
  where
    longest = maximum (0 : map (textWidth fontsize) (lines t))
    roundTo1 x = fromIntegral (round (x * 10) :: Integer) / 10

pad :: Double
pad = 48

-- | Next slot of py2max's GridLayoutManager, and the counters after it.
gridPos :: Double -> Double -> (Int, Int) -> ((Double, Double), (Int, Int))
gridPos patcherWidth w (col, row) = ((x, y), next)
  where
    x = pad + 3 * pad * fromIntegral col
    y = pad + 1.5 * pad * fromIntegral row
    next
      | x + w + 2 * pad > patcherWidth = (0, row + 1)
      | otherwise = (col + 1, row)

-- | Put @inlet@ boxes in a row above the grid and @outlet@ boxes below it,
-- x rising with creation order: Max numbers a patcher's ports by x.
placePorts :: (Int, Int) -> [Box] -> [Box]
placePorts (col, row) bs = map place bs
  where
    hasInlets = any ((== "inlet") . boxClass) bs
    rowStep = 1.5 * pad
    gridRows = fromIntegral (if col == 0 then row else row + 1)
    top = if hasInlets then rowStep else 0
    xs k = zip [boxId b | b <- bs, boxClass b == k] [pad + 3 * pad * i | i <- [0 ..]]
    inXs = xs "inlet"
    outXs = xs "outlet"
    place b
      | Just x <- lookup (boxId b) inXs = b {boxX = x, boxY = pad}
      | Just x <- lookup (boxId b) outXs = b {boxX = x, boxY = pad + top + rowStep * gridRows}
      | otherwise = b {boxY = boxY b + top}

-- * JSON

patcherJson :: St -> Json
patcherJson st =
  JObj $
    merge
      [ ("boxes", JArr (map boxJson (placePorts (stSlot st) (reverse (stBoxes st)))))
      , ("lines", JArr (zipWith lineJson ls (lineOrders ls)))
      ]
      defaultPatcherAttrs
  where
    ls = reverse (stLines st)

boxJson :: Box -> Json
boxJson b =
  JObj [("box", JObj (merge typed (boxAttrs b)))]
  where
    typed =
      [ ("id", JStr (boxKey (boxId b)))
      , ("maxclass", JStr (boxClass b))
      , ("numinlets", JInt (fromIntegral (boxIns b)))
      , ("numoutlets", JInt (fromIntegral (boxOuts b)))
      , ("patching_rect", JArr (map JNum [boxX b, boxY b, boxW b, boxH b]))
      ]
        ++ maybe [] (\t -> [("text", JStr t)]) (boxText b)

lineJson :: Line -> Int -> Json
lineJson (Line (s, si) (d, di)) order =
  JObj
    [ ( "patchline"
      , JObj
          [ ("source", JArr [JStr (boxKey s), JInt (fromIntegral si)])
          , ("destination", JArr [JStr (boxKey d), JInt (fromIntegral di)])
          , ("order", JInt (fromIntegral order))
          ]
      )
    ]

boxKey :: Int -> String
boxKey n = "obj-" ++ show n

strs :: [String] -> Json
strs = JArr . map JStr

-- | Left-biased union of two key lists.
merge :: [Attr] -> [Attr] -> [Attr]
merge l r = l ++ [kv | kv@(k, _) <- r, k `notElem` map fst l]

-- | Keys py2max writes on a new patcher (core/patcher.py, Max 8.5.5).
defaultPatcherAttrs :: [Attr]
defaultPatcherAttrs =
  [ ("fileversion", 1)
  , ("appversion", JObj [("major", 8), ("minor", 5), ("revision", 5), ("architecture", JStr "x64"), ("modernui", 1)])
  , ("classnamespace", JStr "box")
  , ("rect", JArr [JNum 85, JNum 104, JNum 640, JNum 480])
  , ("bglocked", 0)
  , ("openinpresentation", 0)
  , ("default_fontsize", JNum 12)
  , ("default_fontface", 0)
  , ("default_fontname", JStr "Arial")
  , ("gridonopen", 1)
  , ("gridsize", JArr [JNum 15, JNum 15])
  , ("gridsnaponopen", 1)
  , ("objectsnaponopen", 1)
  , ("statusbarvisible", 2)
  , ("toolbarvisible", 1)
  , ("lefttoolbarpinned", 0)
  , ("toptoolbarpinned", 0)
  , ("righttoolbarpinned", 0)
  , ("bottomtoolbarpinned", 0)
  , ("toolbars_unpinned_last_save", 0)
  , ("tallnewobj", 0)
  , ("boxanimatetime", 200)
  , ("enablehscroll", 1)
  , ("enablevscroll", 1)
  , ("devicewidth", JNum 0)
  , ("description", JStr "")
  , ("digest", JStr "")
  , ("tags", JStr "")
  , ("style", JStr "")
  , ("subpatcher_template", JStr "")
  , ("assistshowspatchername", 0)
  , ("dependency_cache", JArr [])
  , ("autosave", 0)
  ]
