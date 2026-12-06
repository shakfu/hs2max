{-# LANGUAGE AllowAmbiguousTypes #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE GADTs #-}
{-# LANGUAGE TypeFamilies #-}
{-# LANGUAGE UndecidableInstances #-}

-- | Typed boxes and cords.
--
-- A box's type carries its Max name, the message kinds each inlet rejects,
-- and the kind each outlet emits. '~>' checks a cord at compile time against
-- those types; the rejections come from py2max's port model.
module MaxGen.Typed
  ( -- * Message kinds
    Msg (..)
  , KnownMsg (..)
  , KnownMsgs (..)
    -- * Boxes and ports
  , Node
  , Out
  , In
  , nodeId
  , out
  , inl
  , Source (..)
  , Sink (..)
  , (~>)
  , (>-)
  , Accepts
    -- * Building
  , Patch
  , runPatch
  , build
  , Atom (..)
  , obj
  , ui
  , message
  , comment
  , raw
  , props
    -- * Subpatchers
  , HL (..)
  , Export (..)
  , subpatcher
  , InletRejects
    -- * Type-level lists
  , Length
  , Replicate
  , Permissive
    -- * Reflection
  , Signature (..)
  , entry
    -- * For object modules
  , unsafeNode
  , atomText
  , hlength
  , hmap
  , newObj
  , inletBox
  , outletBox
  , subpatcherBox
  ) where

import Data.Aeson ((.=))
import Data.Aeson.Types (Pair)
import Data.Aeson.KeyMap qualified as KM
import Data.Kind (Constraint, Type)
import Data.Proxy (Proxy (..))
import Data.String (IsString (..))
import Data.Text (Text)
import Data.Text qualified as T
import GHC.TypeLits
import MaxGen.Layout (boxWidthFor)
import MaxGen.Patch
import MaxGen.Types
import Numeric (showFFloat)

-- | Message kinds, after py2max's @porttypes@. 'MAny' means unknown.
data Msg = Signal | Bang | MInt | MFloat | MList | MAny
  deriving (Eq, Ord, Show, Enum, Bounded)

-- | A box in patcher @s@.
type Node :: Type -> Symbol -> [[Msg]] -> [Msg] -> Type
newtype Node s name ins outs = Node BoxId

-- | Outlet @i@ of a box named @name@, emitting @k@.
type Out :: Type -> Symbol -> Nat -> Msg -> Type
newtype Out s name i k = Out BoxId

-- | Inlet @i@ of a box named @name@, rejecting the kinds in @rej@.
type In :: Type -> Symbol -> Nat -> [Msg] -> Type
newtype In s name i rej = In BoxId

nodeId :: Node s name ins outs -> BoxId
nodeId (Node b) = b

-- * Type-level lists

type Ix :: Nat -> [k] -> Maybe k
type family Ix i xs where
  Ix _ '[] = 'Nothing
  Ix 0 (x ': _) = 'Just x
  Ix i (_ ': xs) = Ix (i - 1) xs

type Length :: [k] -> Nat
type family Length xs where
  Length '[] = 0
  Length (_ ': xs) = 1 + Length xs

type Replicate :: Nat -> k -> [k]
type family Replicate n x where
  Replicate 0 _ = '[]
  Replicate n x = x ': Replicate (n - 1) x

-- | One inlet per element, rejecting nothing.
type Permissive :: [k] -> [[Msg]]
type family Permissive xs where
  Permissive '[] = '[]
  Permissive (_ ': xs) = '[] ': Permissive xs

type Elem :: k -> [k] -> Bool
type family Elem x xs where
  Elem _ '[] = 'False
  Elem x (x ': _) = 'True
  Elem x (_ ': xs) = Elem x xs

type OutAt :: Symbol -> Nat -> [Msg] -> Msg
type family OutAt name i outs where
  OutAt name i outs = FoundOut name i (Length outs) (Ix i outs)

type FoundOut :: Symbol -> Nat -> Nat -> Maybe Msg -> Msg
type family FoundOut name i n m where
  FoundOut _ _ _ ('Just k) = k
  FoundOut name i n 'Nothing =
    TypeError ('Text name ':<>: 'Text " has no outlet " ':<>: 'ShowType i
                 ':<>: 'Text " (it has " ':<>: 'ShowType n ':<>: 'Text ")")

type InAt :: Symbol -> Nat -> [[Msg]] -> [Msg]
type family InAt name i ins where
  InAt name i ins = FoundIn name i (Length ins) (Ix i ins)

type FoundIn :: Symbol -> Nat -> Nat -> Maybe [Msg] -> [Msg]
type family FoundIn name i n m where
  FoundIn _ _ _ ('Just r) = r
  FoundIn name i n 'Nothing =
    TypeError ('Text name ':<>: 'Text " has no inlet " ':<>: 'ShowType i
                 ':<>: 'Text " (it has " ':<>: 'ShowType n ':<>: 'Text ")")

-- * Ports

-- | Outlet @i@, as in @out \@1 osc@.
out :: forall i s name ins outs. Node s name ins outs -> Out s name i (OutAt name i outs)
out (Node b) = Out b

-- | Inlet @i@, as in @inl \@1 dac@.
inl :: forall i s name ins outs. Node s name ins outs -> In s name i (InAt name i ins)
inl (Node b) = In b

-- | A cord's start: an 'Out', or a 'Node' for its outlet 0.
class Source a where
  type SScope a :: Type
  type SName a :: Symbol
  type SIdx a :: Nat
  type SKind a :: Msg
  srcPort :: a -> (BoxId, Int)

instance KnownNat i => Source (Out s name i k) where
  type SScope (Out s name i k) = s
  type SName (Out s name i k) = name
  type SIdx (Out s name i k) = i
  type SKind (Out s name i k) = k
  srcPort (Out b) = (b, natInt @i)

instance Source (Node s name ins outs) where
  type SScope (Node s name ins outs) = s
  type SName (Node s name ins outs) = name
  type SIdx (Node s name ins outs) = 0
  type SKind (Node s name ins outs) = OutAt name 0 outs
  srcPort (Node b) = (b, 0)

-- | A cord's end: an 'In', or a 'Node' for its inlet 0.
class Sink b where
  type KScope b :: Type
  type KName b :: Symbol
  type KIdx b :: Nat
  type KRej b :: [Msg]
  sinkPort :: b -> (BoxId, Int)

instance KnownNat i => Sink (In s name i rej) where
  type KScope (In s name i rej) = s
  type KName (In s name i rej) = name
  type KIdx (In s name i rej) = i
  type KRej (In s name i rej) = rej
  sinkPort (In b) = (b, natInt @i)

instance Sink (Node s name ins outs) where
  type KScope (Node s name ins outs) = s
  type KName (Node s name ins outs) = name
  type KIdx (Node s name ins outs) = 0
  type KRej (Node s name ins outs) = InAt name 0 ins
  sinkPort (Node b) = (b, 0)

-- | The outlet's kind is not among the inlet's rejections. 'KnownMsg' forces
-- the kind, so a missing outlet errors even into an inlet that rejects nothing.
type Accepts :: Type -> Type -> Constraint
type Accepts a b = (KnownMsg (SKind a), Check (Elem (SKind a) (KRej b)) (SName a) (SIdx a) (SKind a) (KName b) (KIdx b))

type Check :: Bool -> Symbol -> Nat -> Msg -> Symbol -> Nat -> Constraint
type family Check bad sn si k dn di where
  Check 'False _ _ _ _ _ = ()
  Check 'True sn si k dn di =
    TypeError ('Text "Cannot connect " ':<>: 'Text sn ':<>: 'Text " outlet " ':<>: 'ShowType si
                 ':<>: 'Text " (" ':<>: 'ShowType k ':<>: 'Text ") to " ':<>: 'Text dn
                 ':<>: 'Text " inlet " ':<>: 'ShowType di ':<>: 'Text ": it rejects " ':<>: 'ShowType k)

-- | Connect an outlet to an inlet of a box in the same patcher.
(~>) :: (Source a, Sink b, SScope a ~ s, KScope b ~ s, Accepts a b) => a -> b -> Patch s ()
a ~> b = addLine (srcPort a) (sinkPort b)

infixl 1 ~>

-- | Pipeline: run the left side, add the right box, wire outlet 0 to inlet 0.
-- @O.metro [250] >- O.random [12] >- O.mtof []@
(>-) ::
  (Source a, SScope a ~ s, Accepts a (Node s name ins outs)) =>
  Patch s a -> Patch s (Node s name ins outs) -> Patch s (Node s name ins outs)
ma >- mk = do
  a <- ma
  n <- mk
  a ~> n
  pure n

infixl 1 >-

-- * Building

build :: (forall s. Patch s ()) -> MaxPat
build p = MaxPat (fst (runPatch p))

-- | An object argument. Numeric and string literals convert to it, so
-- @cycle_ [440]@ and @print ["out"]@ work. Arithmetic on 'Atom' is an error.
data Atom = AInt Integer | AFloat Double | ASym Text
  deriving (Eq, Show)

instance Num Atom where
  fromInteger = AInt
  negate (AInt n) = AInt (negate n)
  negate (AFloat d) = AFloat (negate d)
  negate a = noArith a
  (+) = const . noArith
  (*) = const . noArith
  abs = noArith
  signum = noArith

instance Fractional Atom where
  fromRational = AFloat . fromRational
  (/) = const . noArith

instance IsString Atom where
  fromString = ASym . T.pack

noArith :: Atom -> a
noArith _ = error "MaxGen.Atom: arithmetic is not supported; Num exists for literals"

atomText :: Atom -> Text
atomText = \case
  AInt n -> T.pack (show n)
  AFloat d -> T.pack (showFFloat Nothing d "")
  ASym t
    | T.null t || T.any (== ' ') t -> "\"" <> escaped <> "\""
    | otherwise -> escaped
    where
      -- Max reads , and ; as separators and " as quoting. $ stays: $1 and
      -- #0 in arguments are meant for Max.
      escaped = T.concatMap (\c -> if c `elem` ("\\\",;" :: String) then T.pack ['\\', c] else T.singleton c) t

-- | An object box. Generated constructors in "MaxGen.Objects" call this.
obj ::
  forall name ins outs s.
  (KnownSymbol name, KnownNat (Length ins), KnownNat (Length outs)) =>
  [Text] -> [Atom] -> Patch s (Node s name ins outs)
obj otype args = Node <$> newObj (symText @name) (natInt @(Length ins)) (natInt @(Length outs)) otype (map atomText args)

-- | A @newobj@ box: name, port counts, outlet types, argument text.
newObj :: Text -> Int -> Int -> [Text] -> [Text] -> Patch s BoxId
newObj name nIn nOut otype args =
  addBox "newobj" nIn nOut (boxWidthFor 12 (max nIn nOut) txt, 22) (Just txt) $
    KM.fromList ["outlettype" .= otype]
  where
    txt = T.unwords (name : args)

-- | A UI box (@toggle@, @gain~@, ...). It takes attributes, not arguments.
ui ::
  forall name ins outs s.
  (KnownSymbol name, KnownNat (Length ins), KnownNat (Length outs)) =>
  (Double, Double) -> [Text] -> [Pair] -> Patch s (Node s name ins outs)
ui size otype attrs =
  Node <$> addBox (symText @name) (natInt @(Length ins)) (natInt @(Length outs)) size Nothing
    (KM.fromList attrs `KM.union` KM.fromList ["outlettype" .= otype])

message :: Text -> Patch s (Node s "message" '[ '[], '[]] '[ 'MAny])
message t =
  Node <$> addBox "message" 2 1 (boxWidthFor 12 2 t, 22) (Just t) (KM.fromList ["outlettype" .= [T.empty]])

-- | A comment. Max saves it with one inlet and no outlets.
comment :: Text -> Patch s ()
comment t = () <$ addBox "comment" 1 0 (66, 22) (Just t) KM.empty

-- | An object maxgen has no type for, with stated port counts and no checks:
-- @raw \@2 \@1 "myext 1 2"@. The text is written as given, unescaped.
raw ::
  forall nin nout s.
  (KnownNat nin, KnownNat nout) =>
  Text -> Patch s (Node s "raw" (Replicate nin '[]) (Replicate nout 'MAny))
raw txt = case T.words txt of
  [] -> error "MaxGen.raw: empty object text"
  (name : rest) -> Node <$> newObj name (natInt @nin) (natInt @nout) (replicate (natInt @nout) "") rest

-- | Set box attributes such as @fontsize@ or @bgcolor@.
props :: Node s name ins outs -> [Pair] -> Patch s ()
props (Node b) ps = modifyBox b (\x -> x {boxAttrs = KM.fromList ps `KM.union` boxAttrs x})

-- * Subpatchers

-- | A list indexed by a type-level list.
type HL :: (k -> Type) -> [k] -> Type
data HL f xs where
  HNil :: HL f '[]
  (:&) :: f x -> HL f xs -> HL f (x ': xs)

infixr 5 :&

-- | A port a subpatcher exposes as an outlet.
data Export s k where
  Export :: (Source a, SScope a ~ s, SKind a ~ k) => a -> Export s k

-- | What an outer inlet rejects, given the kind declared for it. A control
-- inlet takes only its declared kind, which its inner @inlet@ then emits. A
-- signal inlet also takes numbers, which gen and MSP read as a constant
-- signal. 'MAny' takes all.
type InletRejects :: [Msg] -> [[Msg]]
type family InletRejects ks where
  InletRejects '[] = '[]
  InletRejects (k ': ks) = InletRejection k ': InletRejects ks

type InletRejection :: Msg -> [Msg]
type family InletRejection k where
  InletRejection 'Signal = '[ 'Bang, 'MList]
  InletRejection 'MAny = '[]
  InletRejection 'Bang = '[ 'Signal, 'MInt, 'MFloat, 'MList]
  InletRejection 'MInt = '[ 'Signal, 'Bang, 'MFloat, 'MList]
  InletRejection 'MFloat = '[ 'Signal, 'Bang, 'MInt, 'MList]
  InletRejection 'MList = '[ 'Signal, 'Bang, 'MInt, 'MFloat]

-- | A @[p name]@ subpatcher, written as a function from its inlets to its
-- outlets. Declare the inlet kinds: @subpatcher \@"fx" \@'[Signal] (\\(i :& HNil) -> ...)@.
-- The inner patcher has its own scope, so outer boxes are out of reach.
subpatcher ::
  forall name ins outs s.
  (KnownSymbol name, MkInlets ins) =>
  (forall t. HL (Out t "inlet" 0) ins -> Patch t (HL (Export t) outs)) ->
  Patch s (Node s name (InletRejects ins) outs)
subpatcher body = do
  let (inner, (nIn, nOut)) = runPatch $ do
        ins <- mkInlets @ins
        exps <- body ins
        n <- exportAll 0 exps
        pure (hlength ins, n)
  Node <$> subpatcherBox (symText @name) nIn nOut inner

-- | A @[p name]@ box holding @inner@, with stated port counts.
subpatcherBox :: Text -> Int -> Int -> Patcher -> Patch s BoxId
subpatcherBox name nIn nOut inner =
  addBox "newobj" nIn nOut (boxWidthFor 12 (max nIn nOut) txt, 22) (Just txt)
    (KM.fromList ["outlettype" .= replicate nOut T.empty, "patcher" .= inner])
  where
    txt = "p " <> name

-- | An @inlet@ or @outlet@ box inside a subpatcher.
inletBox, outletBox :: Patch t BoxId
inletBox = addBox "inlet" 0 1 (30, 30) Nothing (KM.fromList ["outlettype" .= [T.empty]])
outletBox = addBox "outlet" 1 0 (30, 30) Nothing KM.empty

class MkInlets (ks :: [Msg]) where
  mkInlets :: Patch t (HL (Out t "inlet" 0) ks)

instance MkInlets '[] where
  mkInlets = pure HNil

instance MkInlets ks => MkInlets (k ': ks) where
  mkInlets = do
    b <- inletBox
    (Out b :&) <$> mkInlets @ks

exportAll :: Int -> HL (Export t) ks -> Patch t Int
exportAll n = \case
  HNil -> pure n
  Export a :& rest -> do
    o <- outletBox
    addLine (srcPort a) (o, 0)
    exportAll (n + 1) rest

hmap :: (forall x. f x -> a) -> HL f xs -> [a]
hmap f = \case
  HNil -> []
  x :& xs -> f x : hmap f xs

-- | A box handle at any type. Only object modules should call this: the type
-- must match the box's real ports.
unsafeNode :: BoxId -> Node s name ins outs
unsafeNode = Node

hlength :: HL f xs -> Int
hlength = \case
  HNil -> 0
  _ :& xs -> 1 + hlength xs

-- * Reflection

class KnownMsg (k :: Msg) where msgVal :: Msg
instance KnownMsg 'Signal where msgVal = Signal
instance KnownMsg 'Bang where msgVal = Bang
instance KnownMsg 'MInt where msgVal = MInt
instance KnownMsg 'MFloat where msgVal = MFloat
instance KnownMsg 'MList where msgVal = MList
instance KnownMsg 'MAny where msgVal = MAny

class KnownMsgs (ks :: [Msg]) where msgsVal :: [Msg]
instance KnownMsgs '[] where msgsVal = []
instance (KnownMsg k, KnownMsgs ks) => KnownMsgs (k ': ks) where
  msgsVal = msgVal @k : msgsVal @ks

class KnownMsgss (kss :: [[Msg]]) where msgssVal :: [[Msg]]
instance KnownMsgss '[] where msgssVal = []
instance (KnownMsgs ks, KnownMsgss kss) => KnownMsgss (ks ': kss) where
  msgssVal = msgsVal @ks : msgssVal @kss

-- | A constructor's type as a value: name, inlet rejections, outlet kinds.
data Signature = Signature {sigName :: Text, sigIns :: [[Msg]], sigOuts :: [Msg]}
  deriving (Eq, Show)

entry ::
  forall a name ins outs.
  (KnownSymbol name, KnownMsgss ins, KnownMsgs outs) =>
  (forall s. a -> Patch s (Node s name ins outs)) -> Signature
entry _ = Signature (symText @name) (msgssVal @ins) (msgsVal @outs)

-- * Helpers

natInt :: forall n. KnownNat n => Int
natInt = fromIntegral (natVal (Proxy @n))

symText :: forall n. KnownSymbol n => Text
symText = T.pack (symbolVal (Proxy @n))
