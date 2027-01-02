module SignalSpec (spec) where

import Control.Monad (forM_)
import Data.Aeson
import Data.Char (isAlphaNum)
import Data.Aeson.KeyMap qualified as KM
import Data.List (isPrefixOf)
import Data.Text (Text)
import Data.Text qualified as T
import Data.Text.IO qualified as T
import Hs2Max
import Hs2Max.Demo (voice)
import Hs2Max.Demo qualified as Demo
import Hs2Max.Objects qualified as O
import Hs2Max.Py2Max qualified as Py
import Hs2Max.Signal qualified as S
import System.Directory (createDirectoryIfMissing)
import System.Environment (lookupEnv)
import System.Exit (ExitCode (..))
import System.FilePath ((</>))
import System.Process (readProcessWithExitCode)
import Test.Hspec

-- | The code of the single gen box a patch builds, with \n line ends.
genOf :: (forall s. Patch s ()) -> Text
genOf p = case [c | b <- patBoxes (unMaxPat (build p)), Just (String c) <- [KM.lookup "code" (boxAttrs b)]] of
  [c] -> T.replace "\r\n" "\n" c
  cs -> error ("expected one gen box, got " <> show (length cs))

-- | Box texts and cords inside the single msp subpatcher a patch builds.
mspOf :: (forall s. Patch s ()) -> ([Maybe Text], [(Text, Int, Text, Int)])
mspOf p = case [q | b <- patBoxes (unMaxPat (build p)), Just v <- [KM.lookup "patcher" (boxAttrs b)], Success q <- [fromJSON v]] of
  [q] -> ([boxText x | x <- patBoxes q], [(unBoxId a, i, unBoxId c, j) | Patchline (a, i) (c, j) _ <- patLines q])
  qs -> error ("expected one subpatcher, got " <> show (length qs))

gen1 :: (Sig l 'Signal -> Sig l 'Signal) -> Patch s ()
gen1 f = () <$ gen @'[ 'Signal] (\(x :& HNil) -> f x :& HNil)

msp1 :: (Sig 'NoLoop 'Signal -> Sig 'NoLoop 'Signal) -> Patch s ()
msp1 f = () <$ msp @"m" @'[ 'Signal] (\(x :& HNil) -> f x :& HNil)

count :: Text -> Text -> Int
count needle = subtract 1 . length . T.splitOn needle

spec :: Spec
spec = do
  describe "gen backend" $ do
    it "writes one statement per operation" $
      genOf (gen1 (\x -> S.cycle x * 0.2)) `shouldBe` "v1 = cycle(in1);\nv3 = v1 * 0.2;\nout1 = v3;\n"
    it "merges equal subexpressions" $
      count "cycle(" (genOf (gen1 (\x -> S.cycle x + S.cycle x))) `shouldBe` 1
    it "keeps one generator per noise label" $ do
      count "noise()" (genOf (gen1 (\_ -> let n = S.noise "a" in n + n))) `shouldBe` 1
      count "noise()" (genOf (gen1 (\_ -> S.noise "a" + S.noise "b"))) `shouldBe` 2
    it "folds constant subexpressions" $
      genOf (gen1 (\_ -> S.mtof 69 * 2)) `shouldBe` "out1 = 880;\nunused_in1 = in1;\n"
    it "does not fold to a non-finite constant" $
      genOf (gen1 (\_ -> S.mtof 20000)) `shouldBe` "v1 = mtof(20000);\nout1 = v1;\nunused_in1 = in1;\n"
    it "compiles a loop to a History" $
      genOf (gen1 (\x -> feedback (\y -> x * 0.1 + y * 0.9)))
        `shouldBe` "History h1;\nv2 = in1 * 0.1;\nv5 = h1 * 0.9;\nv6 = v2 + v5;\nh1 = v6;\nout1 = v6;\n"
    it "names nested and sibling loops apart" $ do
      let lp a x = feedback (\y -> x * a + y * (1 - a))
          code = genOf (gen1 (\x -> lp 0.5 (lp 0.1 x) + lp 0.2 x))
      [count ("History h" <> T.pack (show k) <> ";") code | k <- [1 .. 4 :: Int]] `shouldBe` [1, 1, 1, 0]
    it "gives the outputs of one feedbacks the same loops" $ do
      let states n x = S.feedbacks (replicate n 1) (\ys -> let vs = [x + sum [y * realToFrac (0.1 / fromIntegral (i + j) :: Double) | (j, y) <- zip [1 :: Int ..] ys] | i <- [1 .. n]] in (vs, vs))
          code = genOf (() <$ gen @Stereo (\(x :& _ :& HNil) -> case states 5 x of { [a, b, c, d, e] -> a + b + c :& d + e :& HNil; _ -> error "five states" }))
      (count "History " code, count " * " code) `shouldBe` (5, 25)
    it "compiles feedback nested 20 deep" $
      count "History " (genOf (gen1 (\x -> iterate (\f v -> feedback (\y -> f (v + y) * 0.5)) id !! 20 $ x))) `shouldBe` 20
    it "writes samplerate in place" $
      genOf (gen1 (\x -> x / S.samplerate)) `shouldBe` "v2 = in1 / samplerate;\nout1 = v2;\n"
    -- 64 nodes, but a tree of 2^64: these finish only if every pass follows sharing.
    it "compiles a value shared 64 levels deep once per node" $
      count " + " (genOf (gen1 (\x -> iterate (\v -> v + v) x !! 64))) `shouldBe` 64
    it "compiles a shared value inside a loop once per node" $ do
      let code = genOf (gen1 (\x -> feedback (\y -> iterate (\v -> v + v * y) x !! 64)))
      (count " + " code, count " * " code) `shouldBe` (64, 64)
    it "writes comparisons and switch as gen functions" $
      genOf (gen1 (\x -> S.switch (S.gt x 0) (S.lt x 1) (S.eq x 2)))
        `shouldBe` "v2 = gt(in1, 0);\nv4 = lt(in1, 1);\nv6 = eq(in1, 2);\nv7 = switch(v2, v4, v6);\nout1 = v7;\n"
    it "folds x + 0, x - 0, x * 1 and x / 1" $
      genOf (gen1 (\x -> (1 * (0 + x) - 0) / 1 * 1)) `shouldBe` "out1 = in1;\n"
    it "keeps x * 0, which is NaN for an infinite x" $
      genOf (gen1 (* 0)) `shouldBe` "v2 = in1 * 0;\nout1 = v2;\n"
    it "keeps sharing through lowering" $
      count "phasor(" (genOf (gen1 (\x -> iterate (\v -> S.phasor v + v) x !! 64))) `shouldBe` 64
    it "keeps an unused input's inlet" $
      genOf (() <$ gen @'[ 'Signal, 'Signal] (\(a :& _ :& HNil) -> a :& HNil))
        `shouldBe` "out1 = in1;\nunused_in2 = in2;\n"
    it "declares a port per input and output" $ do
      let [b] = patBoxes (unMaxPat (build (() <$ gen @'[ 'Signal, 'Signal] (\(a :& b' :& HNil) -> a * b' :& a + b' :& voice a :& HNil))))
      (boxMaxclass b, boxInlets b, boxOutlets b) `shouldBe` ("gen.codebox~", 2, 3)

  describe "README" $ do
    it "shows the gen code the demo emits" $ do
      readme <- T.readFile "README.md"
      -- Skip the fence's info string (e.g. ```text) along with the fence.
      let anchor = "The codebox holds:\n\n```"
          (_, rest) = T.breakOn anchor readme
          body = T.drop 1 (T.dropWhile (/= '\n') (T.drop (T.length anchor) rest))
          block = fst (T.breakOn "```" body)
      (T.null rest, block) `shouldBe` (False, genOf (() <$ Demo.synth))
    it "shows the demo's definitions verbatim" $ do
      readme <- T.readFile "README.md"
      demo <- T.readFile "src/Hs2Max/Demo.hs"
      let defs = snd (T.breakOn "-- Two detuned" demo)
      (T.null defs, defs `T.isInfixOf` readme) `shouldBe` (False, True)
    blocks <- runIO (haskellBlocks <$> T.readFile "README.md")
    forM_ (zip [1 :: Int ..] blocks) $ \(k, (line, src)) ->
      it ("compiles Haskell block " <> show k <> " (line " <> show line <> ") with only the stated extensions") $ do
        createDirectoryIfMissing True (outDir </> "readme")
        let file = outDir </> "readme" </> ("Block" <> show k <> ".hs")
        T.writeFile file (asModule src)
        (code, _, err) <- readProcessWithExitCode "cabal" ["exec", "-v0", "--", "ghc", "-fno-code", "-Werror", file] ""
        (code, err) `shouldBe` (ExitSuccess, "")

  describe "msp backend" $ do
    it "turns constant operands into arguments" $
      fst (mspOf (msp1 (\x -> S.cycle 440 * 0.5 + (1 - x) + 0.25 * x)))
        `shouldBe` [Nothing, Just "cycle~ 440", Just "*~ 0.5", Just "!-~ 1", Just "+~", Just "*~ 0.25", Just "+~", Nothing]
    it "wires two signal operands to both inlets" $
      mspOf (msp1 (\x -> x / S.phasor x))
        `shouldBe` ( [Nothing, Just "phasor~", Just "/~", Nothing]
                   , [("obj-1", 0, "obj-2", 0), ("obj-1", 0, "obj-3", 0), ("obj-2", 0, "obj-3", 1), ("obj-3", 0, "obj-4", 0)]
                   )
    it "gives clip~ its bounds as arguments" $
      fst (mspOf (msp1 (S.clip (-1) 1))) `shouldBe` [Nothing, Just "clip~ -1 1", Nothing]
    it "makes a sig~ for a constant that feeds a cord" $
      fst (mspOf (msp1 (const 0.25))) `shouldBe` [Nothing, Nothing, Just "sig~ 0.25"]
    it "runs switch as selector~ 2, control 2 - (c != 0)" $
      mspOf (msp1 (\x -> S.switch x 1 (-1)))
        `shouldBe` ( [Nothing, Just "!=~ 0", Just "!-~ 2", Just "selector~ 2", Just "sig~ -1", Just "sig~ 1", Nothing]
                   , [("obj-1", 0, "obj-2", 0), ("obj-2", 0, "obj-3", 0), ("obj-3", 0, "obj-4", 0), ("obj-6", 0, "obj-4", 1), ("obj-5", 0, "obj-4", 2), ("obj-4", 0, "obj-7", 0)]
                   )
    it "feeds a comparison to switch without !=~" $
      fst (mspOf (msp1 (\x -> S.switch (S.gt x 0.5) (S.cycle x) x)))
        `shouldBe` [Nothing, Just ">~ 0.5", Just "!-~ 2", Just "cycle~", Just "selector~ 2", Nothing]
    it "runs exp and ** as pow~, with the exponent on the left" $ do
      fst (mspOf (msp1 exp)) `shouldBe` [Nothing, Just "pow~ 2.718281828459045", Nothing]
      mspOf (msp1 (\x -> x ** 2)) `shouldBe` ([Nothing, Just "pow~", Just "sig~ 2", Nothing], [("obj-3", 0, "obj-2", 0), ("obj-1", 0, "obj-2", 1), ("obj-2", 0, "obj-4", 0)])
    it "runs samplerate as the samples in 1000 ms" $
      fst (mspOf (msp1 (const S.samplerate))) `shouldBe` [Nothing, Just "mstosamps~", Just "sig~ 1000", Nothing]
    it "builds no box for x * 1 + 0" $
      mspOf (msp1 (\x -> x * 1 + 0)) `shouldBe` ([Nothing, Nothing], [("obj-1", 0, "obj-2", 0)])
    it "flips a comparison with a constant on the left" $
      fst (mspOf (msp1 (S.gt 1))) `shouldBe` [Nothing, Just "<~ 1", Nothing]
    it "builds a value shared 64 levels deep once per node" $
      length [t | Just t <- fst (mspOf (msp1 (\x -> iterate (\v -> v + v) x !! 64))), t == "+~"] `shouldBe` 64
    it "shares a reused expression as one box" $
      count "cycle~" (T.unwords [t | Just t <- fst (mspOf (msp1 (\x -> let v = voice x in v + v * 0.5)))]) `shouldBe` 2

  describe "py2max" $ do
    py <- runIO (fmap (Py.Py2Max . Py.splitCommand) <$> lookupEnv "HS2MAX_PY2MAX")
    it "validates a patch mixing control, gen and msp" $ case py of
      Nothing -> pendingWith "set HS2MAX_PY2MAX (make test does)"
      Just p -> do
        let tmp = outDir
        createDirectoryIfMissing True tmp
        let pat = tmp </> "hs2max-signal.maxpat"
            synth = do
              pitch <- O.metro [250] >- O.random [12] >- O.plus [60] >- O.mtof []
              g <- gen @'[ 'Signal] $ \(f :& HNil) -> feedback (\y -> voice f * 0.1 + y * 0.9) :& HNil
              m <- msp @"voice" @'[ 'Signal] $ \(f :& HNil) -> voice f :& HNil
              d <- dac (Ch 1 :& Ch 2 :& HNil)
              pitch ~> g
              pitch ~> m
              g ~> d
              m ~> inl @1 d
        Py.save p (Just "flow") pat (build synth)
        Py.validate p pat >>= (`shouldSatisfy` either (const False) ("All checks passed" `isPrefixOf`))

-- | Where tests write files; kept out of the source tree.
outDir :: FilePath
outDir = "build/out"

-- | Haskell code blocks in a Markdown file: the line of each fence, and the
-- code with the fence's indentation removed.
haskellBlocks :: Text -> [(Int, Text)]
haskellBlocks = go . zip [1 ..] . T.lines
  where
    go ls = case break (\(_, l) -> T.strip l == "```haskell") ls of
      (_, (n, fence) : rest) ->
        let indent = T.length (T.takeWhile (== ' ') fence)
            (body, after) = break (\(_, l) -> T.strip l == "```") rest
         in (n, T.unlines [T.drop indent l | (_, l) <- body]) : go (drop 1 after)
      _ -> []

-- | A README block as a module: whole modules as written; declarations and
-- 'Patch' fragments with the extensions and imports the README states. A
-- block whose first line is @-- hs2max-lite@ gets hs2max-lite's instead.
asModule :: Text -> Text
asModule src
  | "{-#" `T.isPrefixOf` src = src
  | any isSignature (T.lines src) = header <> src
  | otherwise = header <> "fragment :: Patch s ()\nfragment = do\n" <> T.unlines (map ("  " <>) (T.lines src)) <> "  pure ()\n"
  where
    isSignature l = case T.words l of
      (name : "::" : _) -> not (" " `T.isPrefixOf` l) && T.all (\c -> c == '_' || c == '\'' || isAlphaNum c) name
      _ -> False
    header = T.unlines (exts <> ["module Main (main) where"] <> imports <> ["main :: IO ()", "main = pure ()"])
    (exts, imports)
      | take 1 (T.lines src) == ["-- hs2max-lite"] =
          ( ["{-# LANGUAGE OverloadedStrings #-}"]
          , ["import Hs2Max.Lite", "import Hs2Max.Lite.Objects qualified as O", "import Hs2Max.Lite.Signal qualified as S"]
          )
      | otherwise =
          ( ["{-# LANGUAGE DataKinds, MonoLocalBinds, OverloadedStrings #-}"]
          , ["import Hs2Max", "import Hs2Max.Objects qualified as O", "import Hs2Max.Signal qualified as S", "import Hs2Max.Sim"]
          )
