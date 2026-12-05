{-# LANGUAGE AllowAmbiguousTypes #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE GADTs #-}
{-# LANGUAGE TypeFamilies #-}
{-# LANGUAGE UndecidableInstances #-}

-- | Objects whose ports follow their arguments. The argument list's type
-- fixes the port count and, where Max fixes it too, the outlet kinds:
-- @trigger (TBang :& TInt :& HNil)@ has a 'Bang' outlet and an 'MInt' outlet.
module MaxGen.Variadic
  ( Lit (..)
  , Trig (..)
  , Ch (..)
  , pack
  , unpack
  , trigger
  , route
  , select
  , gate
  , dac
  , adc
  ) where

import Data.Aeson ((.=))
import Data.Aeson.KeyMap qualified as KM
import Data.Kind (Type)
import Data.Proxy (Proxy (..))
import Data.Text (Text)
import Data.Text qualified as T
import GHC.TypeLits
import MaxGen.Layout (boxWidthFor)
import MaxGen.Patch
import MaxGen.Typed

-- | A literal argument; its kind is what @unpack@ emits for it.
type Lit :: Msg -> Type
data Lit k where
  LInt :: Integer -> Lit 'MInt
  LFloat :: Double -> Lit 'MFloat
  LSym :: Text -> Lit 'MAny

-- | A @trigger@ argument: @b i f l s a@.
type Trig :: Msg -> Type
data Trig k where
  TBang :: Trig 'Bang
  TInt :: Trig 'MInt
  TFloat :: Trig 'MFloat
  TList :: Trig 'MList
  TSym :: Trig 'MAny
  TAny :: Trig 'MAny

-- | An audio channel number.
type Ch :: Msg -> Type
data Ch k where
  Ch :: Int -> Ch 'Signal

type Bangs :: [k] -> [Msg]
type family Bangs xs where
  Bangs '[] = '[]
  Bangs (_ ': xs) = 'Bang ': Bangs xs

type Anys :: [k] -> [Msg]
type family Anys xs where
  Anys '[] = '[]
  Anys (_ ': xs) = 'MAny ': Anys xs

type Snoc :: [k] -> k -> [k]
type family Snoc xs x where
  Snoc '[] x = '[x]
  Snoc (y ': ys) x = y ': Snoc ys x

pack :: HL Lit (k ': ks) -> Patch s (Node s "pack" (Permissive (k ': ks)) '[ 'MList])
pack args = node "pack" (hlength args) 1 [""] (hmap litText args)

unpack :: HL Lit (k ': ks) -> Patch s (Node s "unpack" '[ '[]] (k ': ks))
unpack args = node "unpack" 1 (hlength args) (replicate (hlength args) "") (hmap litText args)

trigger :: HL Trig (k ': ks) -> Patch s (Node s "trigger" '[ '[]] (k ': ks))
trigger args = node "trigger" 1 (hlength args) (replicate (hlength args) "") (hmap trigText args)

-- | One outlet per match plus one for the rest; a right inlet per match.
route :: HL Lit (k ': ks) -> Patch s (Node s "route" (Permissive ('MAny ': k ': ks)) (Snoc (Anys (k ': ks)) 'MAny))
route args = node "route" (hlength args + 1) (hlength args + 1) (replicate (hlength args + 1) "") (hmap litText args)

-- | A bang per match, then the rest.
select :: HL Lit (k ': ks) -> Patch s (Node s "select" (Permissive ('MAny ': k ': ks)) (Snoc (Bangs (k ': ks)) 'MAny))
select args =
  node "select" (hlength args + 1) (hlength args + 1) (replicate (hlength args) "bang" <> [""]) (hmap litText args)

-- | @gate n@: a control inlet, a data inlet and @n@ outlets.
gate :: forall n s. KnownNat n => Patch s (Node s "gate" '[ '[], '[]] (Replicate n 'MAny))
gate = node "gate" 2 n (replicate n "") [T.pack (show n)]
  where
    n = fromIntegral (natVal (Proxy @n))

dac :: HL Ch (k ': ks) -> Patch s (Node s "dac~" (Permissive (k ': ks)) '[])
dac chans = node "dac~" (hlength chans) 0 [] (hmap chText chans)

adc :: HL Ch (k ': ks) -> Patch s (Node s "adc~" '[ '[]] (k ': ks))
adc chans = node "adc~" 1 (hlength chans) (replicate (hlength chans) "signal") (hmap chText chans)

node :: Text -> Int -> Int -> [Text] -> [Text] -> Patch s (Node s name ins outs)
node name nIn nOut otype args =
  unsafeNode <$> addBox "newobj" nIn nOut (boxWidthFor 12 (max nIn nOut) txt, 22) (Just txt)
    (KM.fromList ["outlettype" .= otype])
  where
    txt = T.unwords (name : args)

litText :: Lit k -> Text
litText = atomText . \case
  LInt n -> AInt n
  LFloat d -> AFloat d
  LSym t -> ASym t

trigText :: Trig k -> Text
trigText = \case
  TBang -> "b"
  TInt -> "i"
  TFloat -> "f"
  TList -> "l"
  TSym -> "s"
  TAny -> "a"

chText :: Ch k -> Text
chText (Ch n) = T.pack (show n)
