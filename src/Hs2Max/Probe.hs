{-# LANGUAGE RankNTypes #-}

-- | A patch that records what Max computes for a fixed set of expressions,
-- and a check of that recording against "Hs2Max.Sim".
--
-- 'probePatch' builds a patch that records every probe into a multichannel
-- @buffer~@ and writes it to a float WAV. Each channel's expectation is
-- 'runGen' or 'runMSP' on the code that backend emits, so a mismatch means
-- the interpreter models Max wrongly. The simulator tests then relate those
-- interpreters to the reference.
--
-- A stimulus codebox feeds every probe the same three inputs, all zero
-- until sample 4096 after DSP start, then:
--
-- 1. an impulse;
-- 2. a quarter of the sample rate, so oscillator results do not depend on it;
-- 3. a ramp from -4 in steps of 0.25.
--
-- Channel 1 records the impulse; the checker aligns on it. A fourth output
-- rises at sample 8192 and triggers the WAV write, so a slow audio device
-- start cannot write the buffer before it holds the stimulus.
module Hs2Max.Probe
  ( Probe (..)
  , Body (..)
  , Expect (..)
  , probes
  , channels
  , probePatch
  , recordChannels
  , Wav (..)
  , readWav
  , checkChannel
  , probeLength
  , channelGraphs
  , vectors
  ) where

import Data.Bits (shiftL, (.|.))
import Data.Containers.ListUtils (nubOrd)
import Data.Map.Strict qualified as M
import Data.ByteString (ByteString)
import Data.ByteString qualified as B
import Data.Text (Text)
import Data.Text qualified as T
import Data.Word (Word32, Word64)
import GHC.Float (castWord32ToFloat, castWord64ToDouble)
import Hs2Max.Layout (boxWidthFor)
import Hs2Max.Objects qualified as O
import Hs2Max.Patch (addBox, addLine, modifyBox)
import Hs2Max.Lite.Expr (GNode (..), Graph (..), LoopVar (..), Op (..), compile, lowerGen, lowerMSP)
import Hs2Max.Lite.Expr qualified as E
import Hs2Max.Signal (Loop (..), Sig, feedback, feedbackN, gen, msp, rawGen, term, unsafeInput)
import Hs2Max.Signal qualified as S
import Hs2Max.Sim (runGen, runMSP)
import Hs2Max.Types
import Hs2Max.Typed
import Hs2Max.Variadic (Trig (..), trigger)
import Data.Aeson (Value (String), (.=))
import Data.Aeson qualified as A
import Data.Aeson.KeyMap qualified as KM

-- | Impulse, quarter sample rate, ramp.
type Ins l = (Sig l 'Signal, Sig l 'Signal, Sig l 'Signal)

data Body
  = -- | Compiled by both backends: one channel each.
    Both (forall l. Ins l -> Sig l 'Signal)
  | -- | gen only (loops).
    GenOnly (Ins 'Loop -> Sig 'Loop 'Signal)
  | -- | Both backends, three outputs: one channel per output.
    Both3 (forall l. Ins l -> HL (Sig l) '[ 'Signal, 'Signal, 'Signal])
  | -- | MSP only, three outputs, outlet boxes placed right to left:
    -- the first created is rightmost.
    MSPMirrored (Ins 'NoLoop -> HL (Sig 'NoLoop) '[ 'Signal, 'Signal, 'Signal])

data Expect = Exact | Range Double Double

data Probe = Probe {probeName :: Text, probeQuestion :: Text, probeBody :: Body, probeExpect :: Expect}

probes :: [Probe]
probes =
  [ Probe "identity" "alignment and inlet/outlet passthrough" (Both (\(i, _, _) -> i)) Exact
  , Probe "cycle" "cycle is a cosine starting at phase 0" (Both (\(_, f, _) -> S.cycle f)) Exact
  , Probe "phasor" "phasor outputs the phase, then advances" (Both (\(_, f, _) -> S.phasor f)) Exact
  , Probe "delay3" "delay 3 (gen Delay syntax; delay~ 3 3)" (Both (\(i, _, _) -> S.delay 3 i)) Exact
  , Probe "clip" "clip(x, lo, hi) argument order" (Both (\(_, _, r) -> S.clip (-1) 1 r)) Exact
  , Probe "clipSignalBound" "clip with a signal lower bound, also above the upper bound" (Both (\(_, _, r) -> S.clip (r * 0.5) 2 r)) Exact
  , Probe "divZero" "x / 0 gives 0" (Both (\(_, _, r) -> r / 0)) Exact
  , Probe "sqrtNegative" "sqrt of a negative number gives 0" (Both (\(_, _, r) -> S.sqrt r)) Exact
  , Probe "negativeLiteral" "a negative literal operand (in3 * -0.5)" (Both (\(_, _, r) -> r * (-0.5))) Exact
  , Probe "mtof" "mtof with 440 Hz tuning" (Both (\(_, _, r) -> S.mtof (r + 69))) Exact
  , Probe "tanh" "tanh" (Both (\(_, _, r) -> S.tanh r)) Exact
  , Probe "minMax" "min and max" (Both (\(_, _, r) -> S.max (-1) (S.min 1 r))) Exact
  , Probe "reverseSub" "constant minus signal (!-~)" (Both (\(_, _, r) -> 1 - r)) Exact
  , Probe "reverseDiv" "constant over signal (!/~)" (Both (\(_, _, r) -> 2 / (r + 0.1))) Exact
  , Probe "noise" "noise range is [-1, 1]" (Both (\_ -> S.noise "a")) (Range (-1) 1)
  , Probe "biquad" "biquad~ difference equation and coefficient order" (Both (\(i, _, _) -> S.biquad 0.5 0.3 0.1 (-0.4) 0.2 i)) Exact
  , Probe "slide" "slide~ up then down" (Both (\(i, _, _) -> S.slide 4 2 i)) Exact
  , Probe "slideSignal" "slide~ with a signal slide-up value" (Both (\(_, _, r) -> S.slide (r + 6) 3 r)) Exact
  , Probe "slideBelowOne" "slide values below 1, including 0, act as 1" (Both (\(_, _, r) -> S.slide 0.5 0 r)) Exact
  , Probe "history" "History: one-pole lowpass" (GenOnly (\(i, _, _) -> feedback (\y -> i * 0.1 + y * 0.9))) Exact
  , Probe "comb" "Delay in a loop: read(5) before write" (GenOnly (\(i, _, _) -> feedbackN 5 (\y -> i + y * 0.5))) Exact
  , -- Last, so a recording from before it still lines up with the other channels.
    Probe "outletOrder" "output k leaves outlet k" (Both3 threeOuts) Exact
  , Probe "outletX" "Max numbers outlets by x, not creation order" (MSPMirrored threeOuts) Exact
  , Probe "gt" "gt and >~ with a constant operand" (Both (\(_, _, r) -> S.gt r 0.5)) Exact
  , Probe "gtConstantLeft" "a constant on the left of gt (<~ 1)" (Both (\(_, _, r) -> S.gt 1 r)) Exact
  , Probe "lt" "lt and <~ with two signals" (Both (\(_, _, r) -> S.lt r (r * r - 2))) Exact
  , Probe "eq" "eq and ==~ are 1 only where the ramp is exactly 0" (Both (\(_, _, r) -> S.eq r 0)) Exact
  , Probe "switch" "switch and selector~ 2 with a comparison condition" (Both (\(_, f, r) -> S.switch (S.gt r 0) (S.cycle f) r)) Exact
  , Probe "switchSignal" "switch with a non-boolean condition (!=~ 0, sig~ inputs)" (Both (\(_, _, r) -> S.switch r 1 (-1))) Exact
  , Probe "phasorNegative" "phasor at -sr/4 ramps down within [0, 1]" (Both (\(_, f, _) -> S.phasor (f * (-1)))) Exact
  , Probe "phasorSr" "phasor at exactly sr (a phase step of 1)" (Both (\(_, f, _) -> S.phasor (f * 4))) Exact
  , Probe "phasorAboveSr" "phasor at 1.5 sr (a phase step above 1)" (Both (\(_, f, _) -> S.phasor (f * 6))) Exact
  , Probe "exp" "exp, as pow~ with base e in MSP" (Both (\(_, _, r) -> exp (r * 0.25))) Exact
  , Probe "log" "ln and log~ above 0; the input is kept at 1e-30 or more" (Both (\(_, _, r) -> log r)) Exact
  , Probe "sin" "sin and sinx~ take radians" (Both (\(_, _, r) -> sin r)) Exact
  , Probe "cos" "cos and cosx~ take radians" (Both (\(_, _, r) -> cos r)) Exact
  , Probe "tan" "tan and tanx~ take radians" (Both (\(_, _, r) -> tan (r * 0.25))) Exact
  , Probe "powSignals" "pow(base, exponent), and pow~ with the exponent on the left" (Both (\(_, _, r) -> (r + 5) ** (r * 0.1))) Exact
  , Probe "powBase" "a constant base" (Both (\(_, _, r) -> 2 ** (r * 0.25))) Exact
  , Probe "powExponent" "a constant exponent; 0 where the result is undefined" (Both (\(_, _, r) -> r ** 1.5)) Exact
  , Probe "floor" "floor, as trunc~ less 1 where that rounded up" (Both (\(_, _, r) -> S.floor r)) Exact
  , Probe "samplerate" "samplerate, as mstosamps~ of 1000 ms in MSP" (Both (\(_, f, _) -> f * 4 / S.samplerate)) Exact
  , Probe "coupledLoops" "two History loops and a Delay loop that read each other" (GenOnly coupled) Exact
  ]

-- | Loops of 1, 1 and 3 samples that read each other.
coupled :: Ins 'Loop -> Sig 'Loop 'Signal
coupled (i, _, _) = head (S.feedbacks [1, 1, 3] step)
  where
    step = \case
      [a, b, c] -> let { a' = i + a * 0.5 - b * 0.25; b' = a * 0.75 + c * 0.125 } in ([a', b', a' + b], [a' - b'])
      _ -> error "three loops"

-- | Three outputs that differ from the first sample on.
threeOuts :: Ins l -> HL (Sig l) '[ 'Signal, 'Signal, 'Signal]
threeOuts (i, f, r) = S.cycle f :& S.tanh (S.cycle (f * 2) + S.phasor f) :& r * 0.5 + i :& HNil

-- | Reverse the x order of a subpatcher's outlet boxes, keeping creation order.
mirrorOutlets :: Box -> Box
mirrorOutlets b = case KM.lookup "patcher" (boxAttrs b) of
  Just v | A.Success inner <- A.fromJSON v ->
    let outlets = [boxId o | o <- patBoxes inner, boxMaxclass o == "outlet"]
        xs = M.fromList (zip outlets (reverse [rx (boxRect o) | o <- patBoxes inner, boxMaxclass o == "outlet"]))
        move o = maybe o (\x -> o {boxRect = (boxRect o) {rx = x}}) (M.lookup (boxId o) xs)
     in b {boxAttrs = KM.insert "patcher" (A.toJSON inner {patBoxes = map move (patBoxes inner)}) (boxAttrs b)}
  _ -> error "Hs2Max.Probe.mirrorOutlets: not a subpatcher"


-- | Recorded channels after the impulse: name, question, expected samples.
channels :: [(Text, Text, Expect, [Double])]
channels =
  concat
    [ case probeBody p of
        Both f -> [chan "/gen" (one (viaGen (single f))), chan "/msp" (one (viaMSP id (single f)))]
        GenOnly f -> [chan "/gen" (one (viaGen (single f)))]
        Both3 f ->
          [ chan (backend <> "/out" <> T.pack (show k)) xs
          | (backend, run) <- [("/gen", viaGen f), ("/msp", viaMSP id f)]
          , (k, xs) <- zip [1 :: Int ..] run
          ]
        MSPMirrored f ->
          [chan ("/msp/out" <> T.pack (show k)) xs | (k, xs) <- zip [1 :: Int ..] (viaMSP mirrorOutlets f)]
    | p <- probes
    , let chan suffix xs = (probeName p <> suffix, probeQuestion p, probeExpect p, xs)
    ]
  where
    -- the quarter-rate input is 12000 at the simulator's 48 kHz
    ins = [1 : replicate (probeLength - 1) 0, replicate probeLength 12000, [0.25 * fromIntegral t - 4 | t <- [0 .. probeLength - 1]]]
    boxes :: (forall s. Patch s ()) -> [Box]
    boxes p = patBoxes (unMaxPat (build p))
    one = \case
      [xs] -> xs
      r -> error ("Hs2Max.Probe: expected one output, got " <> show (length r))
    only name = \case
      [Right xss] -> xss
      r -> error ("Hs2Max.Probe: " <> name <> ": " <> show (fmap (fmap length) r))
    viaGen :: (Ins 'Loop -> HL (Sig 'Loop) outs) -> [[Double]]
    viaGen f =
      only "gen" [runGen probeLength ins c | b <- boxes (() <$ gen3 f), Just (String c) <- [KM.lookup "code" (boxAttrs b)]]
    viaMSP :: (Box -> Box) -> (Ins 'NoLoop -> HL (Sig 'NoLoop) outs) -> [[Double]]
    viaMSP edit f =
      only "msp" [runMSP probeLength ins q | b <- map edit (boxes (() <$ msp3 f)), Just v <- [KM.lookup "patcher" (boxAttrs b)], A.Success q <- [A.fromJSON v]]

-- | The graph behind each channel of 'channels', in the same order: the
-- backend, the graph that backend compiles, and the output it recorded.
channelGraphs :: [(Text, Graph, Int)]
channelGraphs =
  concat
    [ case probeBody p of
        Both f -> [viaGen [term (f gIns)] 0, viaMSP [term (f mIns)] 0]
        GenOnly f -> [viaGen [term (f gIns)] 0]
        Both3 f -> [viaGen (hmap term (f gIns)) k | k <- [0 .. 2]] <> [viaMSP (hmap term (f mIns)) k | k <- [0 .. 2]]
        -- the outlet boxes are mirrored, so outlet k carries output 2 - k
        MSPMirrored f -> [viaMSP (hmap term (f mIns)) k | k <- [2, 1, 0]]
    | p <- probes
    ]
  where
    gIns :: Ins 'Loop
    gIns = (unsafeInput 1, unsafeInput 2, unsafeInput 3)
    mIns :: Ins 'NoLoop
    mIns = (unsafeInput 1, unsafeInput 2, unsafeInput 3)
    viaGen ts k = ("gen", compile (lowerGen ts), k)
    viaMSP ts k = ("msp", compile (lowerMSP ts), k)

-- | A recording as test data for other implementations: the stimulus, and
-- for each channel the graph Max ran and the samples it recorded. Format:
-- docs/dev/probe-vectors.md.
vectors :: Wav -> Either String A.Value
vectors (Wav rate (imp : recorded))
  | start >= length imp = Left "no impulse in channel 1"
  | otherwise =
      Right $
        A.object
          [ "format" .= ("hs2max-probe-vectors/1" :: Text)
          , "samplerate" .= rate
          , "length" .= probeLength
          , "inputs" .= [impulse, replicate probeLength (fromIntegral rate / 4), ramp]
          , "channels" .= zipWith3 channel channels channelGraphs aligned
          ]
  where
    start = length (takeWhile (< 0.5) imp)
    aligned = map (take probeLength . drop start) recorded
    impulse = 1 : replicate (probeLength - 1) (0 :: Double)
    ramp = [0.25 * fromIntegral t - 4 | t <- [0 .. probeLength - 1]] :: [Double]
    channel (name, question, ex, _) (backend, g, k) got =
      A.object $
        [ "name" .= name
        , "question" .= question
        , "backend" .= backend
        , "output" .= k
        , "expect" .= case ex of
            Exact -> A.String "exact"
            Range lo hi -> A.object ["range" .= [lo, hi]]
        , "graph" .= graphJson g
        , "recorded" .= got
        ]
          <> ["genexpr" .= E.genCode 3 g | backend == ("gen" :: Text)]
vectors _ = Left "no channels"

graphJson :: Graph -> A.Value
graphJson (Graph nodes loops outs) =
  A.object
    [ "nodes" .= map node nodes
    , "loops" .= [A.object ["id" .= lvId l, "delay" .= lvDelay l, "value" .= lvValue l] | l <- loops]
    , "outputs" .= outs
    ]
  where
    node (i, g) = A.object $ ("id" .= i) : case g of
      GConst c -> ["op" .= ("const" :: Text), "value" .= c]
      GInput k -> ["op" .= ("input" :: Text), "index" .= k]
      GHist h -> ["op" .= ("hist" :: Text), "loop" .= h]
      GApp op as -> ["op" .= opName op, "args" .= as] <> opParams op
    opParams = \case
      Delay n -> ["samples" .= n]
      Noise seed -> ["seed" .= seed]
      _ -> []
    opName :: Op -> Text
    opName = \case
      Add -> "add"
      Sub -> "sub"
      Mul -> "mul"
      Div -> "div"
      Min -> "min"
      Max -> "max"
      Cycle -> "cycle"
      Phasor -> "phasor"
      Noise _ -> "noise"
      Tanh -> "tanh"
      Clip -> "clip"
      Mtof -> "mtof"
      Abs -> "abs"
      Sqrt -> "sqrt"
      Delay _ -> "delay"
      Biquad -> "biquad"
      Slide -> "slide"
      Gt -> "gt"
      Lt -> "lt"
      Equal -> "eq"
      Neq -> "neq"
      Switch -> "switch"
      Selector -> "selector"
      Exp -> "exp"
      Log -> "log"
      Sin -> "sin"
      Cos -> "cos"
      Tan -> "tan"
      Pow -> "pow"
      Floor -> "floor"
      Trunc -> "trunc"
      SampleRate -> "samplerate"
      MsToSamps -> "mstosamps"

single :: (Ins l -> Sig l 'Signal) -> Ins l -> HL (Sig l) '[ 'Signal]
single f x = f x :& HNil

gen3 :: (Ins l -> HL (Sig l) outs) -> Patch s (Node s "gen.codebox~" (InletRejects '[ 'Signal, 'Signal, 'Signal]) outs)
gen3 f = gen @'[ 'Signal, 'Signal, 'Signal] (\(a :& b :& c :& HNil) -> f (a, b, c))

msp3 :: (Ins 'NoLoop -> HL (Sig 'NoLoop) outs) -> Patch s (Node s "probe" (InletRejects '[ 'Signal, 'Signal, 'Signal]) outs)
msp3 f = msp @"probe" @'[ 'Signal, 'Signal, 'Signal] (\(a :& b :& c :& HNil) -> f (a, b, c))

-- | Samples compared per channel. The ramp passes 4 at sample 32, so the
-- signal lower bound of @clipSignalBound@ then exceeds its upper bound.
probeLength :: Int
probeLength = 256

stimulus :: Text
stimulus =
  T.unlines
    [ "History n;"
    , "t = n - 4096;"
    , "on = max(0, min(1, t + 1));"
    , "out1 = on - max(0, min(1, t));"
    , "out2 = on * samplerate / 4;"
    , "out3 = on * (t * 0.25 - 4);"
    , "out4 = n >= 8192;"
    , "n = n + 1;"
    ]

-- | The probe patch; it writes a float WAV to @wavPath@ (absolute) when opened.
probePatch :: FilePath -> Patch s ()
probePatch wavPath = do
  comment "Opening this patch turns DSP on, records, and writes the WAV 8192 samples after DSP starts."
  stim <- rawGen 0 4 stimulus
  let feed b = mapM_ (\k -> addLine (stim, k) (b, k)) [0, 1, 2]
  outs <- fmap concat . mapM id $
    [ case probeBody p of
        Both f -> do
          g <- gen3 (single f)
          m <- msp3 (single f)
          pure [(nodeId g, 0), (nodeId m, 0)]
        GenOnly f -> (\g -> [(nodeId g, 0)]) <$> gen3 (single f)
        Both3 f -> do
          g <- gen3 f
          m <- msp3 f
          pure [(b, k) | b <- [nodeId g, nodeId m], k <- [0, 1, 2]]
        MSPMirrored f -> do
          m <- msp3 f
          modifyBox (nodeId m) mirrorOutlets
          pure [(nodeId m, k) | k <- [0, 1, 2]]
    | p <- probes
    ]
  mapM_ feed (nubOrd (map fst outs))
  recordChannels wavPath (stim, 0) (stim, 3) outs

-- | Record an impulse (channel 1) and signals from DSP start on; write a
-- float WAV to @wavPath@ (absolute) when the signal @done@ rises.
recordChannels :: FilePath -> (BoxId, Int) -> (BoxId, Int) -> [(BoxId, Int)] -> Patch s ()
recordChannels wavPath imp doneSig outs = do
  let nCh = length outs + 1
      recText = "record~ probe " <> T.pack (show nCh)
  rec <- addBox "newobj" nCh 1 (boxWidthFor 12 nCh recText, 22) (Just recText) (KM.fromList ["outlettype" .= ["signal" :: Text]])
  addLine imp (rec, 0)
  mapM_ (\(k, src) -> addLine src (rec, k)) (zip [1 ..] outs)
  buf <- O.buffer_ ["probe", 1000, fromIntegral nCh]
  start <- O.loadbang [] >- trigger (TBang :& TBang :& HNil)
  dsp <- message "; dsp start"
  one <- message "1"
  done <- O.edge_ []
  addLine doneSig (nodeId done, 0)
  write <- message ("samptype float32, writewave " <> atomText (ASym (T.pack wavPath)))
  out @1 start ~> dsp
  out @0 start ~> one
  addLine (nodeId one, 0) (rec, 0)
  done ~> write
  write ~> buf

-- * WAV

data Wav = Wav {wavRate :: Int, wavChannels :: [[Double]]}

-- | Read a float32 or float64 WAV (plain or extensible format).
readWav :: ByteString -> Either String Wav
readWav bs
  | B.take 4 bs /= "RIFF" || B.take 4 (B.drop 8 bs) /= "WAVE" = Left "not a RIFF/WAVE file"
  | otherwise = chunks (B.drop 12 bs) Nothing
  where
    chunks b fmt
      | B.length b < 8 = Left "no data chunk"
      | otherwise =
          let tag = B.take 4 b
              size = fromIntegral (le32 b 4)
              body = B.take size (B.drop 8 b)
              rest = B.drop (8 + size + size `mod` 2) b
           in case tag of
                "fmt "
                  | B.length body < 16 -> Left "fmt chunk too short"
                  | le16 body 0 == 0xFFFE && B.length body < 26 -> Left "extensible fmt chunk too short"
                  | otherwise ->
                      let code = le16 body 0
                          code' = if code == 0xFFFE then le16 body 24 else code
                       in chunks rest (Just (code', le16 body 2, fromIntegral (le32 body 4), le16 body 14))
                "data" -> case fmt of
                  Nothing -> Left "data before fmt"
                  Just (_, nc, _, _) | nc < 1 -> Left "WAV has no channels"
                  Just (3, nc, rate, bits)
                    | bits == 32 -> Right (decode rate nc 4 (\o -> realToFrac (castWord32ToFloat (le32 body o))) body)
                    | bits == 64 -> Right (decode rate nc 8 (\o -> castWord64ToDouble (le64 body o)) body)
                  Just (code, _, _, bits) ->
                    Left ("WAV is format " <> show code <> " at " <> show bits <> " bits; need float32 (buffer~ samptype float32)")
                _ -> chunks rest fmt
    decode rate nc w sample body =
      let frames = B.length body `div` (w * nc)
       in Wav rate [[sample ((f * nc + c) * w) | f <- [0 .. frames - 1]] | c <- [0 .. nc - 1]]
    le16 :: ByteString -> Int -> Int
    le16 b o = fromIntegral (B.index b o) .|. fromIntegral (B.index b (o + 1)) `shiftL` 8
    le32 :: ByteString -> Int -> Word32
    le32 b o = foldr (\k acc -> acc `shiftL` 8 .|. fromIntegral (B.index b (o + k))) 0 [0 .. 3]
    le64 :: ByteString -> Int -> Word64
    le64 b o = foldr (\k acc -> acc `shiftL` 8 .|. fromIntegral (B.index b (o + k))) 0 [0 .. 7]

-- | Compare recorded samples (already aligned) with the expectation.
checkChannel :: Expect -> [Double] -> [Double] -> Either String ()
checkChannel ex want got = case ex of
  Exact
    | length got < length want -> Left "recording too short"
    | otherwise -> case [i | (i, w, g) <- zip3 [0 :: Int ..] want got, not (close w g)] of
        [] -> Right ()
        (i : _) ->
          let near = take 8 . drop (max 0 (i - 2))
           in Left ("first difference at sample " <> show i <> "\nwant " <> show (near want) <> "\n got " <> show (near got))
  Range lo hi
    | all (\x -> lo <= x && x <= hi) got && any (/= head got) got -> Right ()
    | otherwise -> Left ("outside [" <> show lo <> ", " <> show hi <> "] or constant: " <> show (take 8 got))
  where
    -- float32 storage and table-lookup oscillators
    close w g = (isNaN w && isNaN g) || abs (w - g) <= 1e-4 * max 1 (abs w)
