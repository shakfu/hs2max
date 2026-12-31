-- | A patch that records what Max does with objects the playground's player
-- (lite/web/player.js) knows and the probe expressions do not reach.
--
-- The player runs the same .maxpat, so lite/web/check-player.cjs compares the
-- two recordings by channel. It names a channel by its boxes, from the
-- stimulus or loadmess to record~, so no list of names is kept.
module PlayerProbe (playerProbe) where

import Data.Aeson ((.=))
import Data.Aeson.KeyMap qualified as KM
import Data.Text (Text)
import Data.Text qualified as T
import Hs2Max.Layout (boxWidthFor)
import Hs2Max.Patch (Patch, addBox, addLine)
import Hs2Max.Probe (recordChannels)
import Hs2Max.Signal (rawGen)
import Hs2Max.Types (BoxId)

type Src = (BoxId, Int)

-- | The signals that feed the probes. All are 0 for the first 4096 samples,
-- while filters settle; then sample t = 0 has the impulse.
data Stim = Stim {_impulse, ramp, square, freq, step :: Src}

-- | Outlet 5 triggers the WAV write. Only operators already measured in Max
-- are used, so the player makes the same stimulus.
stimulus :: Text
stimulus =
  T.unlines
    [ "History n;"
    , "t = n - 4096;"
    , "on = max(0, min(1, t + 1));"
    , "p = phasor(samplerate / 64);"
    , "out1 = on - max(0, min(1, t));"
    , "out2 = on * (t * 0.25 - 4);"
    , "out3 = on * lt(p, 0.5);"
    , "out4 = on * 1000;"
    , "out5 = on;"
    , "out6 = gt(n, 8191);"
    , "n = n + 1;"
    ]

-- | The probe patch; it writes a float WAV to the path (absolute) when opened.
playerProbe :: FilePath -> Patch s ()
playerProbe wavPath = do
  stim <- rawGen 0 6 stimulus
  let s = Stim (stim, 0) (stim, 1) (stim, 2) (stim, 3) (stim, 4)
  outs <- concat <$> sequence [pure [ramp s, square s, freq s, step s], genProbes s, signalProbes s, controlProbes]
  recordChannels wavPath (stim, 0) (stim, 5) outs

object :: Text -> Int -> Int -> Text -> Patch s BoxId
object kind nIn nOut text =
  addBox "newobj" nIn nOut (boxWidthFor 12 (max nIn nOut) text, 22) (Just text) (KM.fromList ["outlettype" .= replicate nOut kind])

-- | An object fed by signals from its first inlet on; records outlet 0.
sig :: Text -> [Src] -> Patch s [Src]
sig text ins = do
  b <- object "signal" (max 1 (length ins)) 1 text
  mapM_ (\(k, src) -> addLine src (b, k)) (zip [0 ..] ins)
  pure [(b, 0)]

-- | One codebox per operator: Max silences a whole codebox it cannot compile.
-- The last lines read every inlet; Max deletes cords to inlets the code does not.
genProbes :: Stim -> Patch s [Src]
genProbes s = concat <$> mapM one codes
  where
    one code = do
      b <- rawGen 3 1 (code <> "\nunused_in1 = in1;\nunused_in2 = in2;\nunused_in3 = in3;")
      mapM_ (\(k, src) -> addLine src (b, k)) (zip [0 ..] [ramp s, freq s, square s])
      pure [(b, 0)]
    out e = "out1 = " <> e <> ";"
    codes =
      -- is an operator with state evaluated when its branch is not chosen?
      [ out "in1 > 0 ? phasor(in2) : 0"
      , out "switch(in1 > 0, phasor(in2), 0)"
      , "x = 0; if (in1 > 0) { x = phasor(in2); } out1 = x;"
      ]
        <> map
          out
          [ "wrap(in1, -1, 1.5)", "fold(in1, -1, 1.5)", "mod(in1, 3)", "in1 % 3", "in1 % 0", "in1 / 0"
          , "pow(in1, 2)", "pow(in1, 0.5)", "pow(in1, 3)", "pow(in1, -1)", "exp(in1 * 0.1)", "exp2(in1 * 0.1)", "ln(in1)", "log(in1)", "log2(in1)", "log10(in1)", "sqrt(in1)"
          , "sin(in1)", "cos(in1)", "tan(in1)", "asin(in1 * 0.25)", "acos(in1 * 0.25)", "atan(in1)", "atan2(in1, 2)", "sinh(in1 * 0.1)", "cosh(in1 * 0.1)"
          , "floor(in1)", "ceil(in1)", "trunc(in1)", "fract(in1)", "sign(in1)", "abs(in1)", "-in1"
          , "ftom(in1)", "dbtoa(in1)", "atodb(in1)", "mix(in1, 10, 0.25)", "delta(in1)", "clamp(in1, -1, 2)"
          , "in1 >= 0.5", "in1 <= 0.5", "in1 != 0.5", "in1 && in3", "in1 || in3", "!in1", "bool(in1)"
          ]
        <> [ "Param g(2, min=0, max=4); out1 = in1 * g;"
           , "Delay d(16); d.write(in1); out1 = d.read(2.5);"
           , "Delay d(16); out1 = d.read(1); d.write(in1);"
           , "Delay d(16); d.write(in1); out1 = d.read(0);"
           ]

signalProbes :: Stim -> Patch s [Src]
signalProbes (Stim impulse ramp square freq _) =
  concat
    <$> sequence
      ( [sig t [ramp] | t <- ["abs~", "cos~", "trunc~", "ftom~", "dbtoa~", "atodb~", "delta~", "%~ 3", "%~ 0", ">=~ 0.5", "<=~ 0.5", "pow~ 2", "pow~ 0.5", "pow~ -2", "pow~ 0"]]
          <> [sig t [impulse] | t <- ["lores~ 1000 0.5", "lores~ 3000 0.9", "lores~ 500 0", "onepole~ 1000", "onepole~ 8000"]]
          <> [sig t [square] | t <- ["rampsmooth~ 16 8", "rampsmooth~ 50 50"]]
          <> [sig "rampsmooth~ 7 5" [ramp]]
          <> [sig "sah~ 0.5" [ramp, square]]
          <> [sig t [freq] | t <- ["saw~", "tri~", "rect~", "tri~ 0 0.25", "rect~ 0 0.25"]]
          <> [slow t | t <- ["saw~", "tri~", "rect~", "tri~ 0 0.25", "rect~ 0 0.25"]]
          -- longer than the 512-sample signal vector, which is the least delay
          <> [gate 0, gate 1, tap "tapout~ 11", tap "tapout~ 12.505"]
      )
  where
    slow text = do
      m <- sig "*~ 0.1" [freq]
      sig text m
    gate k = do
      c <- object "signal" 1 1 "sig~ 2"
      b <- object "signal" 2 2 "gate~ 2"
      addLine (c, 0) (b, 0)
      addLine ramp (b, 1)
      pure [(b, k)]
    tap text = do
      i <- object "tapconnect" 1 1 "tapin~ 100"
      o <- object "signal" 1 1 text
      addLine ramp (i, 0)
      addLine (i, 0) (o, 0)
      pure [(o, 0)]

-- | Control results, held by sig~: loadmess to one box to sig~.
controlProbes :: Patch s [Src]
controlProbes = concat <$> mapM one cases
  where
    one (msg, make) = do
      l <- object "" 1 1 ("loadmess " <> msg)
      b <- make
      h <- object "signal" 1 1 "sig~ -999"
      addLine (l, 0) (b, 0)
      addLine (b, 0) (h, 0)
      pure [(h, 0)]
    obj t = object "" 5 1 t
    ui mclass attrs = addBox mclass 1 2 (60, 22) Nothing (KM.fromList attrs)
    n k v = k .= (v :: Double)
    float = "floatoutput" .= (1 :: Int)
    cases =
      [ (m, obj t)
      | (t, ms) <-
          [ ("+ 60", ["1.9", "-1.9"]), ("+ 0.5", ["1"]), ("- 3", ["1"]), ("!- 3", ["1"]), ("* 3", ["1.9"])
          , ("/ 2", ["7", "-7"]), ("/ 0", ["7", "-7"]), ("/ 0.", ["7"]), ("/ 2", ["7 0"]), ("/ 2.", ["7 0"]), ("/ 2.", ["7"]), ("!/ 7", ["2", "0"]), ("!/ 7.", ["0"]), ("% 5", ["7", "-7"]), ("% 0", ["7"]), ("% 5", ["7 0"])
          , ("== 2", ["2.5"]), ("!= 2", ["2.5"]), ("< 2", ["1.5"]), ("> 2", ["2.5"]), ("<= 2", ["2.5"]), (">= 2", ["1.5"]), ("&& 2", ["1"]), ("|| 0", ["0"])
          , ("minimum 5", ["7"]), ("maximum 5", ["7.5"]), ("abs", ["-3"]), ("sqrt", ["2"]), ("pow 2", ["3"]), ("pow 0.5", ["2.", "-2."])
          , ("mtof", ["60", "60.5"]), ("ftom", ["445", "445."]), ("ftom 0.", ["445.", "0.", "-1."]), ("dbtoa", ["-6"]), ("atodb", ["0.5", "0"])
          , ("clip 0 10", ["12", "-1.5"]), ("clip 10 0", ["5"])
          , ("scale 0 127 0 10", ["64", "200"]), ("scale 0 127 0. 1.", ["64"]), ("scale 0 127 0. 1. 2.", ["64"]), ("scale 0 127 0. 1. 1.05", ["64", "0"]), ("scale 10 20 5. 7. 1.5", ["15", "10", "8", "22"]), ("scale 0 10 5. 7. 0.5", ["4"]), ("scale 20 10 5. 7. 1.5", ["15"]), ("scale 0 127 0. 1. 2. @classic 0", ["64"]), ("scale 0. 1. 0 10", ["0.55"])
          , ("int", ["2.9", "-2.9"]), ("float", ["2"]), ("change", ["3"]), ("split 0 5", ["3"]), ("random 1", ["bang"]), ("counter 3 5", ["bang"]), ("counter 1 3 5", ["bang"])
          ]
      , m <- ms
      ]
        <> [ ("2.9", ui "number" []), ("900", ui "number" [n "maximum" 10]), ("1", ui "number" [n "minimum" 2]), ("2.75", ui "flonum" [n "maximum" 2.5])
           , ("900", ui "slider" []), ("900", ui "slider" [n "size" 1000]), ("3", ui "slider" [n "size" 11, n "mult" 10, n "min" 5]), ("99", ui "slider" [n "size" 11, n "min" 5])
           , ("3.7", ui "dial" [n "size" 11, n "mult" 10, n "min" 5])
           , ("0.5", ui "dial" [n "size" 1, float]), ("5", ui "dial" [n "size" 1, float]), ("0.5", ui "slider" [n "size" 1, n "mult" 3, n "min" 0.25, float]), ("5", ui "slider" [n "size" 2, float]), ("900", ui "slider" [float])
           , ("3", ui "slider" [n "size" 11, n "mult" 0.5])
           , ("5", ui "toggle" [])
           ]
