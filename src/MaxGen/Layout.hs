-- | Box sizing and placement.
module MaxGen.Layout
  ( textWidth
  , boxWidthFor
  , gridPos
  , pad
  ) where

import Data.Map.Strict qualified as M
import Data.Text (Text)
import Data.Text qualified as T

-- | Advance widths in 1/1000 em from the Helvetica AFM (Arial matches it).
-- Unlisted characters count as 556. Copied from py2max core/common.py.
glyphWidths :: M.Map Char Int
glyphWidths =
  M.fromList $
    [(c, 556) | c <- "0123456789#$_?"]
      <> zip ['a' .. 'z'] [556, 556, 500, 556, 556, 278, 556, 556, 222, 222, 500, 222, 833, 556, 556, 556, 556, 333, 500, 278, 556, 500, 722, 500, 500, 500]
      <> zip ['A' .. 'Z'] [667, 667, 722, 722, 667, 611, 778, 722, 278, 500, 667, 556, 833, 722, 778, 667, 778, 722, 667, 611, 722, 667, 944, 667, 667, 611]
      <> zip
        " !\"%&'()*+,-./:;<=>@[\\]^`{|}~"
        [278, 278, 355, 889, 667, 191, 333, 333, 389, 584, 278, 333, 278, 278, 278, 278, 584, 584, 584, 1015, 278, 278, 278, 469, 333, 334, 260, 334, 584]

-- | Rendered width in px of one line of Arial text.
textWidth :: Double -> Text -> Double
textWidth fontsize t =
  fromIntegral (T.foldl' (\acc c -> acc + M.findWithDefault 556 c glyphWidths) 0 t)
    * fontsize
    / 1000

-- | Width Max gives an object or message box: text plus 10.6 px, at least
-- 15 px per port and 28 px overall (fitted by py2max on 392 Max-saved boxes).
boxWidthFor :: Double -> Int -> Text -> Double
boxWidthFor fontsize ports t =
  roundTo1 $ maximum [longest + 10.6, 15 * fromIntegral ports, 28]
  where
    longest = maximum (0 : map (textWidth fontsize) (T.lines t))
    roundTo1 x = fromIntegral (round (x * 10) :: Int) / 10

pad :: Double
pad = 48

-- | Horizontal grid slot for the next box: py2max's GridLayoutManager.
-- Takes the column and row counters and returns the position and next counters.
gridPos :: Double -> Double -> (Int, Int) -> ((Double, Double), (Int, Int))
gridPos patcherWidth w (col, row) = ((x, y), next)
  where
    x = pad + 3 * pad * fromIntegral col
    y = pad + 1.5 * pad * fromIntegral row
    next
      | x + w + 2 * pad > patcherWidth = (0, row + 1)
      | otherwise = (col + 1, row)
