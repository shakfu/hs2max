-- | The untyped builder under "MaxGen.Typed": ids, placement, boxes and cords.
--
-- @s@ names one patcher, as in 'Control.Monad.ST.ST'. Box handles carry it,
-- so a handle from one patcher cannot be used in another.
module MaxGen.Patch
  ( Patch
  , runPatch
  , addBox
  , addLine
  , modifyBox
  , savePatch
  , loadPatch
  , defaultPatcherAttrs
  ) where

import Control.Monad.State.Strict (State, gets, modify', runState, state)
import Data.Aeson
import Data.Aeson.KeyMap qualified as KM
import Data.Kind (Type)
import Data.Text (Text)
import Data.Text qualified as T
import MaxGen.Layout (gridPos)
import MaxGen.Types

data St = St
  { stNext :: !Int
  , stBoxes :: ![Box] -- newest first
  , stLines :: ![Patchline] -- newest first
  , stSlot :: !(Int, Int)
  }

type Patch :: Type -> Type -> Type
newtype Patch s a = Patch (State St a)
  deriving newtype (Functor, Applicative, Monad)

-- | Run a patch. It cannot fail: the types rule out bad ports and ids.
runPatch :: (forall s. Patch s a) -> (Patcher, a)
runPatch p = case p of
  Patch m ->
    let (a, st) = runState m (St 1 [] [] (0, 0))
     in (Patcher (reverse (stBoxes st)) (reverse (stLines st)) defaultPatcherAttrs, a)

-- | Keys py2max writes on a new patcher (core/patcher.py, Max 8.5.5).
defaultPatcherAttrs :: Object
defaultPatcherAttrs =
  KM.fromList
    [ "fileversion" .= i1
    , "appversion"
        .= object
          [ "major" .= (8 :: Int)
          , "minor" .= (5 :: Int)
          , "revision" .= (5 :: Int)
          , "architecture" .= ("x64" :: Text)
          , "modernui" .= i1
          ]
    , "classnamespace" .= ("box" :: Text)
    , "rect" .= Rect 85 104 640 480
    , "bglocked" .= i0
    , "openinpresentation" .= i0
    , "default_fontsize" .= (12.0 :: Double)
    , "default_fontface" .= i0
    , "default_fontname" .= ("Arial" :: Text)
    , "gridonopen" .= i1
    , "gridsize" .= [15.0 :: Double, 15.0]
    , "gridsnaponopen" .= i1
    , "objectsnaponopen" .= i1
    , "statusbarvisible" .= (2 :: Int)
    , "toolbarvisible" .= i1
    , "lefttoolbarpinned" .= i0
    , "toptoolbarpinned" .= i0
    , "righttoolbarpinned" .= i0
    , "bottomtoolbarpinned" .= i0
    , "toolbars_unpinned_last_save" .= i0
    , "tallnewobj" .= i0
    , "boxanimatetime" .= (200 :: Int)
    , "enablehscroll" .= i1
    , "enablevscroll" .= i1
    , "devicewidth" .= (0.0 :: Double)
    , "description" .= T.empty
    , "digest" .= T.empty
    , "tags" .= T.empty
    , "style" .= T.empty
    , "subpatcher_template" .= T.empty
    , "assistshowspatchername" .= i0
    , "dependency_cache" .= ([] :: [Value])
    , "autosave" .= i0
    ]
  where
    i0 = 0 :: Int
    i1 = 1 :: Int

-- | Add a box at the next grid slot (py2max's grid layout; @py2max optimize@
-- replaces it).
addBox :: Text -> Int -> Int -> (Double, Double) -> Maybe Text -> Object -> Patch s BoxId
addBox mclass nIn nOut (w, h) txt attrs = Patch $ state $ \st ->
  let bid = BoxId ("obj-" <> T.pack (show (stNext st)))
      -- slot width is py2max's default box width, not this box's
      ((x, y), slot') = gridPos 640 66 (stSlot st)
      box = Box bid mclass nIn nOut (Rect x y w h) txt attrs
   in (bid, st {stNext = stNext st + 1, stBoxes = box : stBoxes st, stSlot = slot'})

-- | Add a cord. Max fans parallel cords between one pair apart by @order@.
addLine :: (BoxId, Int) -> (BoxId, Int) -> Patch s ()
addLine src@(s, _) dst@(d, _) = Patch $ do
  ls <- gets stLines
  let order = length [() | l <- ls, fst (lineSrc l) == s, fst (lineDst l) == d]
      line = Patchline src dst (KM.fromList ["order" .= order])
  modify' (\st -> st {stLines = line : stLines st})

modifyBox :: BoxId -> (Box -> Box) -> Patch s ()
modifyBox bid f = Patch $ modify' $ \st ->
  st {stBoxes = [if boxId b == bid then f b else b | b <- stBoxes st]}

savePatch :: FilePath -> MaxPat -> IO ()
savePatch = encodeFile

loadPatch :: FilePath -> IO (Either String MaxPat)
loadPatch = eitherDecodeFileStrict
