-- | The .maxpat data model and its JSON codec.
--
-- Each record types the keys hs2max reads and keeps every other key in an
-- 'Object', so a decoded file re-encodes to the same JSON value.
module Hs2Max.Types
  ( Rect (..)
  , BoxId (..)
  , Box (..)
  , Patchline (..)
  , Patcher (..)
  , MaxPat (..)
  , boxName
  ) where

import Data.Aeson
import Data.Aeson.KeyMap qualified as KM
import Data.Aeson.Types (Parser)
import Data.Text (Text)
import Data.Text qualified as T

data Rect = Rect {rx, ry, rw, rh :: !Double}
  deriving (Eq, Show)

instance ToJSON Rect where
  toJSON (Rect x y w h) = toJSON [x, y, w, h]

instance FromJSON Rect where
  parseJSON v = parseJSON v >>= \case
    [x, y, w, h] -> pure (Rect x y w h)
    xs -> fail ("rect needs 4 numbers, got " <> show (length xs))

newtype BoxId = BoxId {unBoxId :: Text}
  deriving (Eq, Ord, Show, ToJSON, FromJSON)

data Box = Box
  { boxId :: !BoxId
  , boxMaxclass :: !Text
  , boxInlets :: !Int
  , boxOutlets :: !Int
  , boxRect :: !Rect
  , boxText :: !(Maybe Text)
  , boxAttrs :: !Object
  -- ^ every other key: outlettype, fontsize, a subpatcher's "patcher", ...
  }
  deriving (Eq, Show)

-- | The Max object name: the first word of a newobj's text, else the maxclass.
boxName :: Box -> Text
boxName b = case (boxMaxclass b, T.words <$> boxText b) of
  ("newobj", Just (w : _)) -> w
  (mc, _) -> mc

boxKeys :: [Key]
boxKeys = ["id", "maxclass", "numinlets", "numoutlets", "patching_rect", "text"]

instance ToJSON Box where
  toJSON b = object ["box" .= Object (KM.union typed (boxAttrs b))]
    where
      typed =
        KM.fromList $
          [ "id" .= boxId b
          , "maxclass" .= boxMaxclass b
          , "numinlets" .= boxInlets b
          , "numoutlets" .= boxOutlets b
          , "patching_rect" .= boxRect b
          ]
            <> maybe [] (\t -> ["text" .= t]) (boxText b)

instance FromJSON Box where
  parseJSON = withObject "box wrapper" $ \w -> w .: "box" >>= withObject "box" body
    where
      body o =
        Box
          <$> o .: "id"
          <*> o .: "maxclass"
          <*> o .: "numinlets"
          <*> o .: "numoutlets"
          <*> o .: "patching_rect"
          <*> o .:? "text"
          <*> pure (dropKeys boxKeys o)

data Patchline = Patchline
  { lineSrc :: !(BoxId, Int)
  , lineDst :: !(BoxId, Int)
  , lineAttrs :: !Object
  -- ^ order, hidden, midpoints, ...
  }
  deriving (Eq, Show)

instance ToJSON Patchline where
  toJSON l =
    object
      [ "patchline"
          .= Object
            ( KM.union
                (KM.fromList ["source" .= port (lineSrc l), "destination" .= port (lineDst l)])
                (lineAttrs l)
            )
      ]
    where
      port (i, n) = [toJSON i, toJSON n]

instance FromJSON Patchline where
  parseJSON = withObject "patchline wrapper" $ \w ->
    w .: "patchline" >>= withObject "patchline" (\o ->
      Patchline
        <$> (o .: "source" >>= port)
        <*> (o .: "destination" >>= port)
        <*> pure (dropKeys ["source", "destination"] o))
    where
      port :: Value -> Parser (BoxId, Int)
      port v = parseJSON v >>= \case
        [i, n] -> (,) <$> parseJSON i <*> parseJSON n
        _ -> fail "port must be [id, index]"

-- | A patcher dictionary: the top-level one or a subpatcher's.
data Patcher = Patcher
  { patBoxes :: ![Box]
  , patLines :: ![Patchline]
  , patAttrs :: !Object
  -- ^ rect, appversion, fileversion, ...
  }
  deriving (Eq, Show)

instance ToJSON Patcher where
  toJSON p =
    Object $
      KM.union
        (KM.fromList ["boxes" .= patBoxes p, "lines" .= patLines p])
        (patAttrs p)

instance FromJSON Patcher where
  parseJSON = withObject "patcher" $ \o ->
    Patcher
      <$> o .: "boxes"
      <*> o .: "lines"
      <*> pure (dropKeys ["boxes", "lines"] o)

-- | A whole .maxpat file: @{"patcher": {...}}@.
newtype MaxPat = MaxPat {unMaxPat :: Patcher}
  deriving (Eq, Show)

instance ToJSON MaxPat where
  toJSON (MaxPat p) = object ["patcher" .= p]

instance FromJSON MaxPat where
  parseJSON = withObject "maxpat" $ \o -> MaxPat <$> o .: "patcher"

dropKeys :: [Key] -> Object -> Object
dropKeys ks o = foldr KM.delete o ks
