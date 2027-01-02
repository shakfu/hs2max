-- | hs2max-lite against the typed library: same port model, same JSON.
module LiteSpec (spec) where

import Data.Aeson (Value, eitherDecode, toJSON)
import Control.Monad (forM_)
import Data.List (isInfixOf, isPrefixOf)
import Data.ByteString.Lazy.Char8 qualified as BL
import Data.Text qualified as T
import Hs2Max
import Hs2Max.Demo qualified as Demo
import Hs2Max.Dsp qualified as D
import Hs2Max.Lite qualified as L
import Hs2Max.Lite.Json qualified as LJ
import Hs2Max.Lite.Objects qualified as LO
import Hs2Max.Lite.Signal qualified as LS
import Hs2Max.Objects qualified as O
import Hs2Max.Signal qualified as S
import Data.List (sort)
import System.Directory (createDirectoryIfMissing, listDirectory)
import System.Exit (ExitCode (..))
import System.Process (readProcessWithExitCode)
import Test.Hspec

typedSynth :: Patch s ()
typedSynth = do
  pitch <- O.toggle [] >- O.metro [250] >- O.random [12] >- O.mtof []
  osc <- O.cycle_ []
  out' <- O.ezdac_ []
  pitch ~> osc
  osc ~> out'
  osc ~> inl @1 out'
  fx <- subpatcher @"fx" @'[ 'Signal, 'MFloat] $ \(sig :& amt :& HNil) -> do
    g <- O.times_ [0.5]
    sig ~> g
    amt ~> inl @1 g
    pure (Export g :& HNil)
  t <- trigger (TBang :& TInt :& HNil)
  p <- O.print ["a b", 1.5]
  osc ~> fx
  t ~> p
  props osc [("fontsize", toJSON (14 :: Int))]

liteSynth :: L.Patch s ()
liteSynth = do
  pitch <- LO.toggle [] L.>- LO.metro [250] L.>- LO.random [12] L.>- LO.mtof []
  osc <- LO.cycle_ []
  out' <- LO.ezdac_ []
  pitch L.~> osc
  osc L.~> out'
  osc L.~> L.inl 1 out'
  fx <- L.subpatcher "fx" [L.Signal, L.MFloat] $ \ins -> case ins of
    [sig, amt] -> do
      g <- LO.times_ [0.5]
      sig L.~> g
      amt L.~> L.inl 1 g
      pure [L.out 0 g]
    _ -> pure []
  t <- L.trigger [L.TBang, L.TInt]
  p <- LO.print ["a b", 1.5]
  osc L.~> fx
  t L.~> p
  L.props osc [("fontsize", 14)]

-- | Hs2Max.Demo.synth, in lite.
liteDemo :: L.Patch s ()
liteDemo = do
  pitch <- LO.toggle [] L.>- LO.metro [250] L.>- LO.random [12] L.>- LO.plus [60] L.>- LO.mtof []
  left <- L.gen 1 $ \ins -> [smooth (voice (head ins))]
  right <- L.msp "voice" 1 $ \ins -> [voice (head ins * 0.5)]
  speakers <- LO.ezdac_ []
  pitch L.~> left
  pitch L.~> right
  left L.~> speakers
  right L.~> L.inl 1 speakers
  where
    voice f = LS.tanh ((LS.cycle f + LS.cycle (f * 1.005)) * 0.4)
    smooth x = LS.feedback (\y -> x * 0.1 + y * 0.9)

-- | Every operator, in both backends.
typedAll :: Patch s ()
typedAll = do
  _ <- gen @'[ 'Signal, 'Signal] $ \(a :& b :& HNil) -> allOps a b :& S.feedbackN 3 (\y -> a + y * 0.5) :& HNil
  _ <- msp @"all" @'[ 'Signal, 'Signal] $ \(a :& b :& HNil) -> allOps a b :& HNil
  pure ()
  where
    allOps a b =
      S.clip (-1) b (S.biquad 0.5 0.3 0.1 (-0.4) 0.2 (S.slide 2 b (S.delay 4 (S.phasor a + S.noise "n"))))
        + S.sqrt (abs a) / S.mtof (S.min a 60) - S.max (1 - b) (2 / a) * S.cycle 440

liteAll :: L.Patch s ()
liteAll = do
  _ <- L.gen 2 $ \ins -> case ins of
    [a, b] -> [allOps a b, LS.feedbackN 3 (\y -> a + y * 0.5)]
    _ -> []
  _ <- L.msp "all" 2 $ \ins -> case ins of
    [a, b] -> [allOps a b]
    _ -> []
  pure ()
  where
    allOps a b =
      LS.clip (-1) b (LS.biquad 0.5 0.3 0.1 (-0.4) 0.2 (LS.slide 2 b (LS.delay 4 (LS.phasor a + LS.noise "n"))))
        + LS.sqrt (abs a) / LS.mtof (LS.min a 60) - LS.max (1 - b) (2 / a) * LS.cycle 440

-- | Every DSP helper, in each backend that runs it.
typedDsp :: Patch s ()
typedDsp = do
  _ <- gen @'[ 'Signal, 'Signal] $ \(a :& b :& HNil) -> dspOps a b :& loopOps a b :& HNil
  _ <- msp @"dsp" @'[ 'Signal, 'Signal] $ \(a :& b :& HNil) -> dspOps a b :& HNil
  pure ()

liteDsp :: L.Patch s ()
liteDsp = do
  _ <- L.gen 2 $ \ins -> case ins of
    [a, b] -> [dspOps a b, loopOps a b]
    _ -> []
  _ <- L.msp "dsp" 2 $ \ins -> case ins of
    [a, b] -> [dspOps a b]
    _ -> []
  pure ()

dspOps :: D.Dsp s => s -> s -> s
dspOps a b = l * D.decay 20 a - r + D.wrap 0 1 (D.rising a) * exp a + log b ** sin a + cos b * tan a
  where
    (l, r) = D.pan a (D.peak 900 1 3 (D.notch 50 9 (D.bandpass 900 2 (D.highpass 90 1 (D.lowpass 900 1 (D.onePole 9000 (D.saw b)))))))

liteValue :: (forall s. L.Patch s ()) -> Either String Value
liteValue p = case L.build p of
  Left errs -> Left (unlines errs)
  Right (L.MaxPat j) -> eitherDecode (BL.pack (LJ.encode j))

loopOps :: D.DspLoop s => s -> s -> s
loopOps a b = sum (D.fdn [3, 5] 90 2000 (D.hold a b)) * D.adsr 1 2 0.5 3 a + D.band (D.svf a 2 b)

-- | The ```haskell blocks of a markdown file, in order.
haskellBlocks :: String -> [String]
haskellBlocks = go . lines
  where
    go ls = case dropWhile (/= "```haskell") ls of
      _ : rest -> let (body, after) = break (== "```") rest in unlines body : go (drop 1 after)
      [] -> []

-- | A README block as a module: fragments get the usual imports, and a
-- block without @main@ gets an empty one.
asLiteModule :: String -> String
asLiteModule src = unlines (pragmas <> header <> body <> mainDef)
  where
    (pragmas, body) = span ("{-#" `isPrefixOf`) (lines src)
    header
      | any ("import " `isPrefixOf`) body = []
      | otherwise = ["import Hs2Max.Lite", "import qualified Hs2Max.Lite.Objects as O", "import qualified Hs2Max.Lite.Signal as S"]
    mainDef = if any ("main ::" `isPrefixOf`) body then [] else ["main :: IO ()", "main = pure ()"]

spec :: Spec
spec = describe "lite" $ do
  blocks <- runIO (haskellBlocks <$> readFile "lite/README.md")
  forM_ (zip [1 :: Int ..] blocks) $ \(k, src) ->
    it ("README block " <> show k <> " compiles") $ do
      createDirectoryIfMissing True "build/out/lite-readme"
      let file = "build/out/lite-readme/Block" <> show k <> ".hs"
      writeFile file (asLiteModule src)
      (code, _, err) <- readProcessWithExitCode "cabal" ["exec", "-v0", "--", "ghc", "-fno-code", "-Werror", file] ""
      (code, err) `shouldBe` (ExitSuccess, "")
  examples <- runIO (sort . filter (".hs" `T.isSuffixOf`) . map T.pack <$> listDirectory "examples/lite")
  forM_ examples $ \f ->
    it ("examples/lite/" <> T.unpack f <> " compiles with GHC") $ do
      (code, _, err) <- readProcessWithExitCode "cabal" ["exec", "-v0", "--", "ghc", "-fno-code", "-Werror", "examples/lite/" <> T.unpack f] ""
      (code, err) `shouldBe` (ExitSuccess, "")
  it "has the typed library's port model for every object" $
    [(L.specName s, map (map show) (L.specIns s), map show (L.specOuts s)) | s <- LO.specs]
      `shouldBe` [(T.unpack (sigName s), map (map show) (sigIns s), map show (sigOuts s)) | s <- O.signatures]
  it "writes the same JSON as the typed library" $
    liteValue liteSynth `shouldBe` Right (toJSON (build typedSynth))
  it "compiles the demo's gen and msp boxes as the typed library does" $
    liteValue liteDemo `shouldBe` Right (toJSON (build Demo.synth))
  it "compiles every signal operator as the typed library does" $
    liteValue liteAll `shouldBe` Right (toJSON (build typedAll))
  it "compiles every DSP helper as the typed library does" $
    liteValue liteDsp `shouldBe` Right (toJSON (build typedDsp))
  it "rejects a box from another patcher" $ do
    (code, _, err) <-
      readProcessWithExitCode "cabal" ["exec", "-v0", "--", "ghc", "-fno-code", "-ilite/src", "lite/test/fail/ScopeEscape.hs"] ""
    code `shouldNotBe` ExitSuccess
    err `shouldSatisfy` ("Couldn't match type" `isInfixOf`)
