module SimSpec (spec) where

import Data.Aeson (Value (..), fromJSON)
import Data.Aeson qualified as A
import Data.Aeson.KeyMap qualified as KM
import Data.ByteString qualified as B
import Data.Text (Text)
import Data.Text qualified as T
import Hs2Max
import Hs2Max.Signal qualified as S
import Hs2Max.Probe
import Hs2Max.Sim
import System.Directory (doesFileExist)
import Test.Hspec
import Test.QuickCheck

-- * Random expressions

data BOp = BAdd | BSub | BMul | BDiv | BMin | BMax | BGt | BLt | BEq deriving (Show, Enum, Bounded)

data UOp = UTanh | UAbs | USqrt | UMtof | UCycle | UPhasor deriving (Show, Enum, Bounded)

-- | An expression over inputs 1 and 2. 'EY' reads the innermost loop.
data E = EIn Int | EC Double | EB BOp E E | EU UOp E | EClip E E E | ENoise Int | EDelay Int E | ELoop Int E | EY
  | EBiquad [Double] E | ESlide E E E | ESwitch E E E
  deriving (Show)

genE :: Bool -> Int -> Gen E
genE loops n
  | n <= 0 = leaf
  | otherwise =
      frequency $
        [ (2, leaf)
        , (4, EB <$> arbitraryBoundedEnum <*> sub <*> sub)
        , (3, EU <$> arbitraryBoundedEnum <*> sub)
        , (1, EClip <$> sub <*> sub <*> sub)
        , (1, EDelay <$> choose (1, 4) <*> sub)
        , (1, EBiquad <$> elements stable <*> sub)
        , (1, ESlide <$> sub <*> sub <*> sub)
        , (1, ESwitch <$> sub <*> sub <*> sub)
        ]
          <> [(2, ELoop <$> choose (1, 3) <*> genE loops (n - 1)) | loops]
  where
    sub = genE loops (n `div` 2)
    -- lowpass, a two-pole resonator, and a DC blocker
    stable = [[0.1, 0, 0, -0.9, 0], [0.5, 0.3, 0.1, -0.4, 0.2], [1, -1, 0, -0.9997, 0]]
    leaf =
      frequency $
        [ (3, EIn <$> choose (1, 2))
        , (3, EC <$> elements [-2, -0.5, 0, 0.25, 1, 3, 69, 440])
        , (1, ENoise <$> choose (0, 1))
        ]
          <> [(2, pure EY) | loops]

-- | Build a signal. @loop@ closes 'ELoop'; @ys@ are the enclosing loop values.
toSig :: (Int -> (Sig l 'Signal -> Sig l 'Signal) -> Sig l 'Signal) -> [Sig l 'Signal] -> [Sig l 'Signal] -> E -> Sig l 'Signal
toSig loop ins = go
  where
    go ys = \case
      EIn k -> ins !! (k - 1)
      EC c -> realToFrac c
      EB o a b -> bop o (go ys a) (go ys b)
      EU o a -> uop o (go ys a)
      EClip a b c -> S.clip (go ys b) (go ys c) (go ys a)
      ENoise k -> S.noise (if k == 0 then "a" else "b")
      EDelay d a -> S.delay d (go ys a)
      ELoop d body -> loop d (\y -> go (y : ys) body)
      EBiquad [a0, a1, a2, b1, b2] a -> S.biquad a0 a1 a2 b1 b2 (go ys a)
      EBiquad cs _ -> error ("EBiquad: " <> show cs)
      ESlide u d a -> S.slide (go ys u) (go ys d) (go ys a)
      ESwitch c a b -> S.switch (go ys c) (go ys a) (go ys b)
      EY -> case ys of
        (y : _) -> y
        [] -> ins !! 0
    bop = \case
      BAdd -> (+)
      BSub -> (-)
      BMul -> (*)
      BDiv -> (/)
      BMin -> S.min
      BMax -> S.max
      BGt -> S.gt
      BLt -> S.lt
      BEq -> S.eq
    uop = \case
      UTanh -> S.tanh
      UAbs -> abs
      USqrt -> S.sqrt
      UMtof -> S.mtof
      UCycle -> S.cycle
      UPhasor -> S.phasor

noLoop :: Int -> (Sig l 'Signal -> Sig l 'Signal) -> Sig l 'Signal
noLoop _ _ = error "no loops here"

-- * Running the backends

nSamples :: Int
nSamples = 48

inputsGen :: Gen [[Double]]
inputsGen = vectorOf 2 (vectorOf nSamples (choose (-3, 3)))

-- | Code of the one gen box, and the patcher of the one msp box, in a patch.
emitted :: MaxPat -> ([Text], [Patcher])
emitted (MaxPat p) =
  ( [c | b <- patBoxes p, Just (String c) <- [KM.lookup "code" (boxAttrs b)]]
  , [q | b <- patBoxes p, Just v <- [KM.lookup "patcher" (boxAttrs b)], A.Success q <- [fromJSON v]]
  )

-- | Reference, gen and (for loop-free graphs) MSP outputs of two outputs.
viaGen :: (forall l. [Sig l 'Signal] -> (Sig l 'Signal, Sig l 'Signal)) -> [[Double]] -> Either String [[Double]]
viaGen f ins = case emitted (build (() <$ gen @'[ 'Signal, 'Signal] (\(a :& b :& HNil) -> let (x, y) = f [a, b] in x :& y :& HNil))) of
  ([code], _) -> runGen nSamples ins code
  _ -> Left "no gen box"

-- | 'viaGen' for expressions with loops.
viaGenLoop :: ([Sig 'Loop 'Signal] -> (Sig 'Loop 'Signal, Sig 'Loop 'Signal)) -> [[Double]] -> Either String [[Double]]
viaGenLoop f ins = case emitted (build (() <$ gen @Stereo (\(a :& b :& HNil) -> let (x, y) = f [a, b] in x :& y :& HNil))) of
  ([code], _) -> runGen nSamples ins code
  _ -> Left "no gen box"

viaMSP :: ([Sig 'NoLoop 'Signal] -> (Sig 'NoLoop 'Signal, Sig 'NoLoop 'Signal)) -> [[Double]] -> Either String [[Double]]
viaMSP f ins = case emitted (build (() <$ msp @"m" @'[ 'Signal, 'Signal] (\(a :& b :& HNil) -> let (x, y) = f [a, b] in x :& y :& HNil))) of
  (_, [q]) -> runMSP nSamples ins q
  _ -> Left "no msp box"

reference :: [Sig l 'Signal] -> (Sig l 'Signal, Sig l 'Signal) -> [[Double]] -> [[Double]]
reference _ (x, y) ins = simulate nSamples ins [x, y]

inputs2 :: [Sig l 'Signal]
inputs2 = [S.unsafeInput 1, S.unsafeInput 2]

-- | Equal as doubles, NaN equal to NaN.
same :: [[Double]] -> [[Double]] -> Bool
same a b = length a == length b && and (zipWith (\xs ys -> length xs == length ys && and (zipWith eq xs ys)) a b)
  where
    eq x y = (isNaN x && isNaN y) || x == y || abs (x - y) <= 1e-9 * max 1 (abs x)

agree :: (forall l. [Sig l 'Signal] -> (Sig l 'Signal, Sig l 'Signal)) -> [[Double]] -> Property
agree f ins =
  let ref = reference inputs2 (f inputs2) ins
      -- MSP keeps a phasor~ phase of exactly 1, which the reference wraps to 0
      refMSP = let (x, y) = f inputs2 in simulateMSP nSamples ins [x, y]
   in counterexample (show ref) $
        conjoin
          [ counterexample "gen differs" (fmap (same ref) (viaGen f ins) === Right True)
          , counterexample "msp differs" (fmap (same refMSP) (viaMSP f ins) === Right True)
          ]

approx :: [Double] -> [Double] -> Expectation
approx a b = same [a] [b] `shouldBe` True

impulse :: [Double]
impulse = 1 : replicate (nSamples - 1) 0

spec :: Spec
spec = do
  describe "reference semantics" $ do
    let x = S.unsafeInput 1
        run1 = head . simulate nSamples [impulse] . pure
    it "one-pole lowpass: y = 0.1 x + 0.9 y[-1]" $
      run1 (feedback (\y -> x * 0.1 + y * 0.9)) `approx` [0.1 * 0.9 ^ t | t <- [0 .. nSamples - 1]]
    it "comb: an echo every 5 samples, halving" $
      run1 (S.feedbackN 5 (\y -> x + y * 0.5))
        `approx` [if t `mod` 5 == 0 then 0.5 ^ (t `div` 5) else 0 | t <- [0 .. nSamples - 1]]
    -- y[t] = t - y[t-2] gives y[4k+2] = y[4k+3] = 2k + 2
    it "renders 200000 samples in linear time" $
      let inp = S.unsafeInput 1
          outs = simulate 200000 [[fromIntegral t | t <- [0 .. 199999 :: Int]]] [S.delay 3 inp, S.feedbackN 2 (\y -> inp - y)]
       in map (drop 199998) outs `shouldBe` [[199995, 199996], [100000, 100000]]
    it "delay shifts by its length" $
      run1 (S.delay 3 x) `approx` (replicate 3 0 <> take (nSamples - 3) impulse)
    it "phasor ramps by frequency / sample rate" $
      take 5 (run1 (S.phasor 12000)) `approx` [0, 0.25, 0.5, 0.75, 0]
    it "cycle is a cosine" $
      take 3 (run1 (S.cycle 12000)) `approx` [1, cos (pi / 2), -1]
    it "biquad as a one-pole lowpass: b1 is subtracted" $
      run1 (S.biquad 0.1 0 0 (-0.9) 0 x) `approx` [0.1 * 0.9 ^ t | t <- [0 .. nSamples - 1]]
    it "biquad feedforward taps a0 a1 a2" $
      run1 (S.biquad 1 0.5 0.25 0 0 x) `approx` ([1, 0.5, 0.25] <> replicate (nSamples - 3) 0)
    it "biquad b2 reads y two samples back" $
      run1 (S.biquad 1 0 0 0 (-0.5) x) `approx` [if even t then 0.5 ^ (t `div` 2) else 0 | t <- [0 .. nSamples - 1]]
    it "slide rises by 1/up and falls by 1/down" $
      run1 (S.slide 4 2 x) `approx` [0.25 * 0.5 ^ t | t <- [0 .. nSamples - 1]]
    it "slide values below 1 act as 1" $
      run1 (S.slide 0.5 0 x) `approx` impulse
    it "comparisons give 1 or 0" $
      simulate 4 [[-1, 0, 1, 0]] [S.gt x 0, S.lt x 0, S.eq x 0] `shouldBe` [[0, 0, 1, 0], [1, 0, 0, 0], [0, 1, 0, 1]]
    it "switch passes a where c is not 0" $
      head (simulate 4 [[0, 2, -1, 0]] [S.switch x 5 (-5)]) `approx` [-5, 5, 5, -5]

  describe "backends agree with the reference" $ do
    it "on arithmetic with constants on either side" $
      property $ forAll inputsGen $ agree (\[a, b] -> (1 - a / 3 + 0.25 * b, S.min (2 / b) (S.max a 0.5)))
    it "on clip with signal and constant bounds" $
      property $ forAll inputsGen $ agree (\[a, b] -> (S.clip (-1) 1 a, S.clip b 2 a))
    it "on oscillators, noise, sharing and delays" $
      property $ forAll inputsGen $ agree $ \[a, b] ->
        let n = S.noise "a"
            o = S.cycle (S.mtof (a * 10 + 60))
         in (o + n + n, S.delay 2 (o * S.phasor b) + 0.5)
    it "on biquad" $
      property $ forAll inputsGen $ agree (\[a, b] -> (S.biquad 0.5 0.3 0.1 (-0.4) 0.2 a, S.biquad 1 (-1) 0 (-0.9997) 0 (a * b)))
    it "on slide with constant and signal slide values" $
      property $ forAll inputsGen $ agree (\[a, b] -> (S.slide 4 2 a, S.slide (b + 2) b a))
    it "on slide when the slide value not taken is NaN" $
      -- inf - inf is NaN; the input falls, so slide reads only down
      let nan = let m = S.mtof 20000 + 0 * S.unsafeInput 1 in m - m
          ins = [[-1, -2, -3, -4]]
          f :: Sig l 'Signal -> Sig l 'Signal
          f = S.slide nan 2
       in case emitted (build (() <$ gen @Mono (\(x :& HNil) -> f x :& HNil))) of
            ([code], _) -> runGen 4 ins code `shouldBe` Right (simulate 4 ins [f (S.unsafeInput 1)])
            _ -> expectationFailure "no gen box"
    it "on biquad and slide inside a loop that they read (gen)" $
      property $ forAll inputsGen $ \ins ->
        let f :: [Sig 'Loop 'Signal] -> (Sig 'Loop 'Signal, Sig 'Loop 'Signal)
            -- the outer loop's value differs from the inner one, so reading the wrong one shows
            f [a, b] = (feedback (\y -> S.biquad 0.5 0 0 0.3 0 (a + y * 0.5) * 0.5), feedback (\y -> S.slide 3 (y + b) (a + y) + 0.25))
            f _ = error "two inputs"
            ref = simulate nSamples ins (let (p, q) = f inputs2 in [p, q])
         in fmap (same ref) (viaGenLoop f ins) === Right True
    it "on comparisons with constants on either side" $
      property $ forAll inputsGen $ agree (\[a, b] -> (S.gt a 0.5 + S.lt 1 b + S.gt 0 a, S.eq a b + S.eq 0.25 (a * 0) + S.lt a b))
    it "on switch with a comparison, a signal and a constant condition" $
      property $ forAll inputsGen $ agree (\[a, b] -> (S.switch (S.gt a b) (S.cycle a) b, S.switch a 1 (-1) + S.switch (b * 0) a 2))
    it "on a constant output" $
      property $ forAll inputsGen $ agree (\_ -> (0.25, S.mtof 69))
    it "on random loop-free expressions" $
      property $ forAll (sized (\n -> (,) <$> genE False n <*> genE False n)) $ \(e1, e2) ->
        forAll inputsGen $ agree (\ins -> (toSig noLoop ins [] e1, toSig noLoop ins [] e2))
    it "gen agrees on random expressions with loops" $
      property $ forAll (sized (\n -> (,) <$> genE True n <*> genE True n)) $ \(e1, e2) ->
        forAll inputsGen $ \ins ->
          let f :: [Sig 'Loop 'Signal] -> (Sig 'Loop 'Signal, Sig 'Loop 'Signal)
              f is = (toSig S.feedbackN is [] e1, toSig S.feedbackN is [] e2)
              ref = simulate nSamples ins (let (p, q) = f inputs2 in [p, q])
              code = case emitted (build (() <$ gen @'[ 'Signal, 'Signal] (\(a :& b :& HNil) -> let (p, q) = f [a, b] in p :& q :& HNil))) of
                ([c], _) -> c
                _ -> error "no gen box"
           in counterexample (show code) (fmap (same ref) (runGen nSamples ins code) === Right True)
    it "on Karplus-Strong (gen)" $ do
      let ks :: Sig 'Loop 'Signal -> Sig 'Loop 'Signal
          ks excite = S.feedbackN 50 (\y -> excite + (y + S.delay 1 y) * 0.498)
          ins = [impulse]
          ref = simulate nSamples ins [ks (S.unsafeInput 1)]
      case emitted (build (() <$ gen @'[ 'Signal] (\(e :& HNil) -> ks e :& HNil))) of
        ([code], _) -> fmap (same ref) (runGen nSamples ins code) `shouldBe` Right True
        _ -> expectationFailure "no gen box"

  describe "readWav" $
    it "rejects a truncated fmt chunk" $
      either id (const "parsed") (wavRate <$> readWav "RIFF\0\0\0\0WAVEfmt \16\0\0\0\3\0")
        `shouldBe` "fmt chunk too short"

  it "outletX expects the outletOrder msp outputs in reverse" $ do
    let msp name = [w | (n, _, _, w) <- channels, (name <> "/msp/") `T.isPrefixOf` n]
    msp "outletX" `shouldBe` reverse (msp "outletOrder")

  describe "probe vectors" $ do
    it "pair each channel with a graph of its backend" $
      ( length channelGraphs
      , [n | ((n, _, _, _), (b, _, _)) <- zip channels channelGraphs, not (("/" <> b <> "/") `T.isInfixOf` (n <> "/"))]
      )
        `shouldBe` (length channels, [])
    it "test/data/probe-vectors.json is current (make probe-vectors)" $ do
      v <- (>>= vectors) . readWav <$> B.readFile "test/data/probe.wav"
      file <- A.eitherDecodeFileStrict "test/data/probe-vectors.json"
      (file :: Either String Value) `shouldBe` v

  probeSpec

-- | Checks a recording by Max of @make probe@'s patch: build/out/probe.wav
-- if present, else the trimmed copy in test/data (@make probe-fixture@).
probeSpec :: Spec
probeSpec = describe "Max agrees with the simulator (probe.wav)" $ do
  local <- runIO (doesFileExist "build/out/probe.wav")
  let wavPath = if local then "build/out/probe.wav" else "test/data/probe.wav"
  have <- runIO (doesFileExist wavPath)
  wav <- if have then runIO (readWav <$> B.readFile wavPath) else pure (Left "missing")
  case wav of
    Left _ | not have -> it "has a recording" (pendingWith "run make probe, open build/out/probe.maxpat in Max")
    Left e -> it "reads the recording" (expectationFailure e)
    Right (Wav rate (imp : recorded)) -> do
      let start = length (takeWhile (< 0.5) imp)
          aligned = map (take probeLength . drop start) recorded
      it ("finds the impulse (recorded at " <> show rate <> " Hz)") $
        (start < length imp, length recorded <= length channels) `shouldBe` (True, True)
      -- New probes go last, so an older recording lacks only trailing channels.
      sequence_
        [ it (T.unpack name <> ": " <> T.unpack question) $ case got of
            Just xs -> either expectationFailure pure (checkChannel ex want xs)
            Nothing -> pendingWith "not in this recording; run make probe and record again"
        | ((name, question, ex, want), got) <- zip channels (map Just aligned <> repeat Nothing)
        ]
    Right _ -> it "reads the recording" (expectationFailure "no channels")
