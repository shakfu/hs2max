-- | "Hs2Max.Dsp" by what each helper does to a signal, not by its code.
module DspSpec (spec) where

import Control.Exception (evaluate)
import Control.Monad (forM_)
import Data.Aeson (Result (..), Value (..), fromJSON)
import Data.Aeson.KeyMap qualified as KM
import Data.Text qualified as T
import Hs2Max
import Hs2Max.Dsp qualified as D
import Hs2Max.Signal qualified as S
import Hs2Max.Sim
import Test.Hspec

x :: SigS l
x = S.unsafeInput 1

run :: Int -> [Double] -> SigS 'Loop -> [Double]
run n input s = head (simulate n [input] [s])

impulse :: [Double]
impulse = 1 : replicate 9599 0

-- | Gain in dB at a frequency, from 0.2 s of impulse response.
gainAt :: Double -> SigS 'Loop -> Double
gainAt hz s = 10 * logBase 10 (part cos ^ (2 :: Int) + part sin ^ (2 :: Int))
  where
    h = run 9600 impulse s
    part f = sum (zipWith (\a t -> a * f (2 * pi * hz * t / sampleRate)) h [0 ..])

near :: Double -> Double -> Double -> Expectation
near tolerance want got = got `shouldSatisfy` (\g -> abs (g - want) <= tolerance)

-- | Energy off the harmonics over energy on them, in dB. The fundamental is
-- bin 127 of 2048, so every harmonic falls on a bin and aliases do not.
aliasing :: (SigS 'Loop -> SigS 'Loop) -> Double
aliasing osc = 10 * logBase 10 (sum (map power off) / sum (map power on))
  where
    n = 2048 :: Int
    xs = drop n (run (2 * n) [] (osc (realToFrac (127 * sampleRate / 2048))))
    (on, off) = ([k | k <- [1 .. 1023], k `mod` 127 == 0], [k | k <- [1 .. 1023], k `mod` 127 /= 0])
    power :: Int -> Double
    power k = part cos ^ (2 :: Int) + part sin ^ (2 :: Int)
      where part f = sum (zipWith (\a t -> a * f (2 * pi * fromIntegral (k * t `mod` n) / fromIntegral n)) xs [0 :: Int ..])

-- | Helpers that run in both backends, on input 1.
inBoth :: [(String, SigS l)]
inBoth =
  [ ("decay", D.decay 1 x)
  , ("onePole", D.onePole 800 x)
  , ("saw", D.saw 700)
  , ("saw, falling", D.saw (-700))
  , ("saw of a signal", D.saw (x * 300))
  , ("lowpass", D.lowpass 800 2 x)
  , ("highpass", D.highpass 800 2 x)
  , ("bandpass", D.bandpass 800 2 x)
  , ("notch", D.notch 800 2 x)
  , ("peak", D.peak 800 2 6 x)
  , ("decay, moving", D.decay (abs x + 1) x)
  , ("onePole, moving", D.onePole (abs x * 900) x)
  , ("rising", D.rising x)
  , ("wrap", D.wrap (-0.5) 1 x)
  , ("pan", let (l, r) = D.pan (abs x * 0.3) x in l - r)
  ]

spec :: Spec
spec = describe "Hs2Max.Dsp" $ do
  it "decay falls to 1/e of the click" $
    near 1e-9 (exp (-1)) (run 961 impulse (D.decay 20 x) !! 960)
  it "decay 0 passes the click alone" $
    take 3 (run 3 impulse (D.decay 0 x)) `shouldBe` [1, 0, 0]
  it "decay starts again at each click" $
    run 200 [if t == 100 then 1 else 0 | t <- [0 .. 199 :: Int]] (D.decay 5 x) !! 100 `shouldBe` 1
  it "rising marks each rise above 0 once" $
    run 6 [1, 1, 0, -1, 2, 3] (D.rising x) `shouldBe` [1, 0, 0, 0, 1, 0]
  it "wrap keeps a value in its range" $
    run 5 [-1.5, -1, 0, 1, 2.5] (D.wrap (-1) 1 x) `shouldBe` [0.5, -1, 0, -1, 0.5]
  it "adsr reaches 1 in its attack, its sustain, and 1% in its release" $ do
    let y = run 9600 (replicate 4800 1 <> replicate 4800 0) (D.adsr 10 20 0.5 40 x)
    (maximum (take 470 y) < 1, maximum (take 490 y)) `shouldBe` (True, 1)
    near 0.006 0.505 (y !! (480 + 960))
    near 1e-3 0.5 (y !! 4799)
    near 1e-3 0.005 (y !! (4800 + 1920))
  it "adsr starts again from its level when the gate returns" $ do
    let y = run 3000 (replicate 1000 1 <> replicate 100 0 <> replicate 1900 1) (D.adsr 10 20 0.5 40 x)
    (y !! 1101 > y !! 1099, maximum (drop 1101 y)) `shouldBe` (True, 1)
  it "adsr with times of 0 follows the gate" $
    near 0.02 0.5 (run 20 (replicate 20 1) (D.adsr 0 0 0.5 0 x) !! 19)
  it "hold keeps the value at the trigger" $
    head (simulate 5 [[0, 1, 0, 1, 0], [5, 6, 7, 8, 9]] [D.hold x (S.unsafeInput 2)]) `shouldBe` [0, 6, 6, 8, 8]

  it "onePole is 3 dB down at its cutoff, and 1 at 0 Hz" $ do
    near 0.05 (-3.01) (gainAt 1000 (D.onePole 1000 x))
    near 0.001 0 (gainAt 0 (D.onePole 1000 x))
  it "svf has the gains of its three filters" $ do
    let y = D.svf 1000 (sqrt 0.5) x
    near 0.01 (-3.01) (gainAt 1000 (D.low y))
    near 0.01 (-3.01) (gainAt 1000 (D.high y))
    near 0.01 0 (gainAt 1000 (D.band y))
    near 0.01 0 (gainAt 0 (D.low y))
    near 0.05 0 (gainAt 23000 (D.high y))
  it "svf peaks by its q" $
    near 0.01 (20 * logBase 10 8) (gainAt 1000 (D.low (D.svf 1000 8 x)))
  it "svf equals the cookbook filters while it stands still" $
    forM_ [(D.low, D.lowpass), (D.band, D.bandpass), (D.high, D.highpass)] $ \(part, fixed) ->
      maximum (map abs (zipWith (-) (run 2000 impulse (part (D.svf 3000 2 x))) (run 2000 impulse (fixed 3000 2 x)))) `shouldSatisfy` (< 1e-9)
  it "svf stays bounded while its cutoff jumps over the whole range" $ do
    let noisy = [if (t * 7919) `mod` 13 < 6 then 1 else -1 | t <- [0 .. 9599 :: Int]]
        cutoff = D.hold (S.gt (S.noise "when") 0.9) (S.noise "where" * 30000)
    maximum (map abs (run 9600 noisy (D.low (D.svf cutoff 2 x)))) `shouldSatisfy` (< 20)
  forM_ [("lowpass", D.lowpass, 0, 23000), ("highpass", D.highpass, 23000, 0)] $ \(name, f, passed, stopped) ->
    it (name <> " is 3 dB down at its cutoff, passes one side and stops the other") $ do
      let y = f 1000 (sqrt 0.5) x
      near 0.01 (-3.01) (gainAt 1000 y)
      near 0.05 0 (gainAt passed y)
      gainAt stopped y `shouldSatisfy` (< -60)
  it "bandpass has gain 1 at its center and a width of hz / q" $ do
    let y = D.bandpass 1000 2 x
    near 0.01 0 (gainAt 1000 y)
    -- the cookbook's 3 dB edges for Q 2, warped by the bilinear transform
    near 0.1 (-3.01) (gainAt 781 y)
    near 0.1 (-3.01) (gainAt 1280 y)
  it "notch stops its center and passes the rest" $ do
    gainAt 1000 (D.notch 1000 2 x) `shouldSatisfy` (< -60)
    near 0.05 0 (gainAt 50 (D.notch 1000 2 x))
  it "peak changes its center by the gain asked for" $
    forM_ [6, -6] $ \db -> do
      near 0.01 db (gainAt 1000 (D.peak 1000 2 db x))
      near 0.05 0 (gainAt 50 (D.peak 1000 2 db x))
  it "a cutoff above half the sample rate stays stable" $
    maximum (map abs (run 9600 impulse (D.lowpass 30000 1 x))) `shouldSatisfy` (< 2)

  it "saw aliases at least 15 dB less than a plain phasor" $
    aliasing D.saw `shouldSatisfy` (< aliasing (\f -> S.phasor f * 2 - 1) - 15)
  it "saw rises at a positive frequency and falls at a negative one" $ do
    let middle f = let ys = run 40 [] (D.saw f) in ys !! 30 - ys !! 20
    (middle 480 > 0, middle (-480) < 0) `shouldBe` (True, True)
  it "fdn falls by 60 dB in its time" $ do
    -- 1 MHz: no damping, so every frequency falls at the same rate
    let y = run 9600 impulse (sum (D.fdn [149, 211, 263, 293] 200 1000000 x))
        level from = 10 * logBase 10 (sum [v * v | v <- take 2400 (drop from y)])
    near 1.5 (-30) (level 7200 - level 2400)
  it "fdn stays bounded with a time near for ever" $
    maximum (map abs (run 9600 impulse (sum (D.fdn [7, 11, 13] 1000000 1000000 x)))) `shouldSatisfy` (< 4)
  it "pan keeps the power" $
    forM_ [0, 0.25, 0.5, 1] $ \p -> do
      let (l, r) = D.pan (realToFrac p) x
          at1 s = head (run 1 [1] s)
          (a, b) = (at1 l, at1 r)
      near 1e-9 1 (a * a + b * b)
      near 1e-9 p (b * b)

  describe "runs the same in gen and MSP as in the reference" $ do
    let n = 200
        wave = [sin (0.05 * fromIntegral t) * 2 | t <- [0 .. n - 1 :: Int]]
        attrs k p = [v | b <- patBoxes (unMaxPat p), Just v <- [KM.lookup k (boxAttrs b)]]
        only r = case r of { [y] -> Right y; _ -> Left "expected one box" }
        same want got = (length want == length got && and (zipWith (\a b -> abs (a - b) <= 1e-9) want got)) `shouldBe` True
    forM_ (zip3 (map fst (inBoth @'Loop)) (map snd inBoth) (map snd inBoth)) $ \(name, forGen, forMsp) ->
      it name $ do
        let codes = [c | String c <- attrs "code" (build (() <$ gen @Mono (\(_ :& HNil) -> forGen :& HNil)))]
            patchers = [q | v <- attrs "patcher" (build (() <$ msp @"m" @Mono (\(_ :& HNil) -> forMsp :& HNil))), Success q <- [fromJSON v]]
        either expectationFailure (same (run n wave forGen) . head) (mapM (runGen n [wave]) codes >>= only)
        either expectationFailure (same (head (simulateMSP n [wave] [forMsp])) . head) (mapM (runMSP n [wave]) patchers >>= only)

  describe "runs the same in gen as in the reference" $
    forM_ [("adsr", D.adsr 1 1 0.5 1 x), ("svf", D.low (D.svf (abs x * 5000) 3 x)), ("fdn", sum (D.fdn [7, 11, 13] 50 4000 x)), ("hold", D.hold (D.rising x) (S.noise "n"))] $ \(name, s) ->
      it name $ do
        let n = 300
            input = [sin (0.05 * fromIntegral t) * 2 | t <- [0 .. n - 1 :: Int]]
            codes = [c | b <- patBoxes (unMaxPat (build (() <$ gen @Mono (\(_ :& HNil) -> s :& HNil)))), Just (String c) <- [KM.lookup "code" (boxAttrs b)]]
        case traverse (runGen n [input]) codes of
          Right [[y]] -> maximum (map abs (zipWith (-) y (run n input s))) `shouldSatisfy` (< 1e-9)
          r -> expectationFailure (show (fmap length r))

  describe "infinite and NaN constants" $
    forM_ [("infinite", 1 / 0), ("NaN", 0 / 0)] $ \(name, c) ->
      it ("are an error: " <> name) $ do
        let code s = evaluate (T.length (S.genCode 1 (S.compile [S.term (s :: SigS 'Loop)])))
            failure = errorCall "Hs2Max.Signal: a constant is infinite or not a number"
        code (x * realToFrac (c :: Double)) `shouldThrow` failure
        code (S.biquad c 0 0 0 0 x) `shouldThrow` failure
