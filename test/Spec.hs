module Main (main) where

import Control.Monad (forM_)
import Data.Aeson
import Data.Aeson.KeyMap qualified as KM
import Data.ByteString.Lazy qualified as BL
import Data.List (isInfixOf, isPrefixOf, sort)
import Data.Map.Strict qualified as M
import Data.Scientific (toRealFloat)
import Data.Text (Text)
import Data.Text qualified as T
import Hs2Max
import Hs2Max.Layout (boxWidthFor)
import Hs2Max.Objects qualified as O
import Hs2Max.Py2Max qualified as Py
import Hs2Max.Signal qualified as S
import DspSpec qualified
import SignalSpec qualified
import SimSpec qualified
import LiteSpec qualified
import System.Directory (createDirectoryIfMissing, listDirectory)
import System.Environment (lookupEnv)
import System.Exit (ExitCode (..))
import System.FilePath ((</>))
import System.Process (readProcessWithExitCode)
import Test.Hspec

boxes :: MaxPat -> [Box]
boxes = patBoxes . unMaxPat

lines' :: MaxPat -> [((Text, Int), (Text, Int))]
lines' mp = [((unBoxId a, i), (unBoxId b, j)) | Patchline (a, i) (b, j) _ <- patLines (unMaxPat mp)]

boxJSON :: Box -> Value
boxJSON b = case toJSON b of
  Object o | Just v <- KM.lookup "box" o -> v
  v -> v

attr :: Key -> Box -> Maybe Value
attr k = KM.lookup k . boxAttrs

-- Box dicts py2max 0.7.0 writes for its README quick start with layout="grid".
py2maxBoxes :: [Value]
py2maxBoxes =
  [ object ["id" .= s "obj-1", "maxclass" .= s "newobj", "numinlets" .= i 2, "numoutlets" .= i 1, "patching_rect" .= [48, 48, 68.3, 22 :: Double], "outlettype" .= [s "signal"], "text" .= s "cycle~ 440"]
  , object ["id" .= s "obj-2", "maxclass" .= s "gain~", "numinlets" .= i 1, "numoutlets" .= i 2, "patching_rect" .= [192, 48, 22, 140 :: Double], "outlettype" .= [s "signal", s ""]]
  , object ["id" .= s "obj-3", "maxclass" .= s "ezdac~", "numinlets" .= i 2, "numoutlets" .= i 0, "patching_rect" .= [336, 48, 45, 45 :: Double], "outlettype" .= ([] :: [Text])]
  ]
  where
    s = id :: Text -> Text
    i = id :: Int -> Int

quickStart :: MaxPat
quickStart = build $ do
  osc <- O.cycle_ [440]
  gain <- O.gain_ []
  d <- O.ezdac_ []
  osc ~> gain
  gain ~> d
  gain ~> inl @1 d

-- | Extensions the library's common stanza enables, for the must-fail cases.
ghcExts :: [String]
ghcExts = ["-XGHC2021", "-XOverloadedStrings", "-XLambdaCase", "-XDerivingStrategies", "-XDataKinds", "-XMonoLocalBinds"]

data Oracle = Oracle {oIns :: [[Text]], oOuts :: [Text]}

instance FromJSON Oracle where
  parseJSON = withObject "oracle" $ \o -> Oracle <$> o .: "ins" <*> o .: "outs"

main :: IO ()
main = do
  failCases <- sort . filter (".hs" `isSuffix`) <$> listDirectory "test/fail"
  hspec $ do
    SignalSpec.spec
    SimSpec.spec
    DspSpec.spec
    LiteSpec.spec
    describe "objects" $ do
      it "write the same boxes as py2max for its quick start" $
        map boxJSON (boxes quickStart) `shouldBe` py2maxBoxes
      it "number parallel cords between one pair" $
        [KM.lookup "order" a | Patchline _ _ a <- patLines (unMaxPat quickStart)]
          `shouldBe` map (Just . Number) [0, 0, 1]
      it "render atoms as Max text" $
        map boxText (boxes (build (O.print [1, 0.5, "a b", "x"] >> pure ())))
          `shouldBe` [Just "print 1 0.5 \"a b\" x"]
      it "escape separators, quotes and empty symbols, but not $" $
        map boxText (boxes (build (O.print ["a,b;", "say \"hi\"", "", "$1", "c\\d"] >> pure ())))
          `shouldBe` [Just "print a\\,b\\; \"say \\\"hi\\\"\" \"\" $1 c\\\\d"]
      it "write raw text as given" $
        map boxText (boxes (build (raw @1 @1 "route a, b \"c d\"" >> pure ())))
          `shouldBe` [Just "route a, b \"c d\""]
      it "type the ramp-end outlet of line~ and curve~ as Bang" $
        map sigOuts [entry O.line_, entry O.curve_] `shouldBe` [[Signal, Bang], [Signal, Bang]]
      it "use the symbol Max accepts for operator objects" $
        map boxText (boxes (build (O.times_ [2] >> O.plus [] >> pure ())))
          `shouldBe` [Just "*~ 2", Just "+"]
      it "match py2max box widths" $
        map (uncurry (boxWidthFor 12)) [(2, "cycle~ 440"), (1, "p sub"), (2, "hello")]
          `shouldBe` [68.3, 40.0, 35.9]

    describe "variadic objects" $ do
      let ports mp = [(boxText b, boxInlets b, boxOutlets b, attr "outlettype" b) | b <- boxes mp]
      it "trigger: one typed outlet per argument" $
        ports (build (trigger (TBang :& TInt :& TFloat :& HNil) >> pure ()))
          `shouldBe` [(Just "trigger b i f", 1, 3, Just (toJSON ["", "", "" :: Text]))]
      it "select: a bang outlet per match, then the rest" $
        ports (build (select (LInt 1 :& LSym "a" :& HNil) >> pure ()))
          `shouldBe` [(Just "select 1 a", 3, 3, Just (toJSON ["bang", "bang", "" :: Text]))]
      it "pack, gate, dac~, adc~" $
        ports
          ( build $ do
              _ <- pack (LInt 0 :& LFloat 0.5 :& LSym "x" :& HNil)
              _ <- gate @3
              _ <- dac (Ch 1 :& Ch 2 :& HNil)
              _ <- adc (Ch 3 :& HNil)
              pure ()
          )
          `shouldBe` [ (Just "pack 0 0.5 x", 3, 1, Just (toJSON [T.empty]))
                     , (Just "gate 3", 2, 3, Just (toJSON ["", "", "" :: Text]))
                     , (Just "dac~ 1 2", 2, 0, Just (toJSON ([] :: [Text])))
                     , (Just "adc~ 3", 1, 1, Just (toJSON ["signal" :: Text]))
                     ]

    describe "subpatcher" $ do
      let mp = build $ do
            src <- O.noise_ []
            fx <- subpatcher @"fx" @'[ 'Signal, 'MFloat] $ \(sig :& amt :& HNil) -> do
              g <- O.times_ []
              sig ~> g
              amt ~> inl @1 g
              pure (Export g :& Export sig :& HNil)
            amount <- O.flonum []
            src ~> fx
            amount ~> inl @1 fx
            _ <- O.print []
            pure ()
          p = head (boxes mp)
          inner = case attr "patcher" (boxes mp !! 1) of
            Just v | Success x <- fromJSON v -> x
            _ -> error "no nested patcher"
      it "declares one port per inlet and export" $
        map (\b -> (boxText b, boxInlets b, boxOutlets b)) [boxes mp !! 1]
          `shouldBe` [(Just "p fx", 2, 2)]
      it "holds inlets, the body, then outlets" $
        map boxMaxclass (patBoxes inner) `shouldBe` ["inlet", "inlet", "newobj", "outlet", "outlet"]
      it "wires exports to outlets in order" $
        lines' (MaxPat inner)
          `shouldBe` [ (("obj-1", 0), ("obj-3", 0))
                     , (("obj-2", 0), ("obj-3", 1))
                     , (("obj-3", 0), ("obj-4", 0))
                     , (("obj-1", 0), ("obj-5", 0))
                     ]
      it "places inlets and outlets left to right in port order" $ do
        let xs k = [rx (boxRect b) | b <- patBoxes inner, boxMaxclass b == k]
            rising v = and (zipWith (<) v (drop 1 v))
        (xs "inlet", rising (xs "inlet"), rising (xs "outlet")) `shouldBe` (take 2 (xs "inlet"), True, True)
        length (xs "outlet") `shouldBe` 2
      it "places msp outlets left to right past a grid wrap" $ do
        let mspInner = case map (attr "patcher") (boxes (build (() <$ msp @"x" @Mono @Stereo (\(f :& HNil) -> S.cycle f :& S.tanh (S.cycle (f * 2) + S.phasor f) :& HNil)))) of
              [Just v] | Success x <- fromJSON v -> x
              _ -> error "no msp patcher"
            outX = [(rx (boxRect b), boxId b) | b <- patBoxes mspInner, boxMaxclass b == "outlet"]
        map fst outX `shouldSatisfy` (\v -> length v == 2 && and (zipWith (<) v (drop 1 v)))
      it "is wired from the outer patcher" $ do
        boxText p `shouldBe` Just "noise~"
        lines' mp `shouldBe` [(("obj-1", 0), ("obj-2", 0)), (("obj-3", 0), ("obj-2", 1))]

    describe "generated types agree with py2max" $ do
      oracle <- runIO (either error id <$> eitherDecodeFileStrict "test/data/oracle.json" :: IO (M.Map Text Oracle))
      let probes = ["Signal", "Bang", "MInt", "MFloat"]
          sigs = M.fromList [(sigName g, g) | g <- O.signatures]
      it "covers the same objects" $
        M.keys sigs `shouldBe` M.keys oracle
      it "rejects what py2max's message_error rejects, per inlet" $
        forM_ (M.toList oracle) $ \(name, o) ->
          ( name
          , map (sort . filter (`elem` probes) . map (T.pack . show)) (maybe [] sigIns (M.lookup name sigs))
          )
            `shouldBe` (name, map sort (oIns o))
      it "emits what py2max's outlet_emits reports, per outlet" $
        forM_ (M.toList oracle) $ \(name, o) ->
          (name, map (T.pack . show) (maybe [] sigOuts (M.lookup name sigs))) `shouldBe` (name, oOuts o)

    describe "must not compile" $
      forM_ failCases $ \f -> it f $ do
        expect <- drop (length ("-- expect: " :: String)) . head . lines <$> readFile ("test/fail" </> f)
        (code, _, err) <-
          readProcessWithExitCode "cabal" (["exec", "-v0", "--", "ghc", "-fno-code"] <> ghcExts <> ["test/fail" </> f]) ""
        code `shouldNotBe` ExitSuccess
        err `shouldSatisfy` (expect `isInfixOf`)

    describe "must compile" $
      it "SigS, Mono and Stereo without DataKinds" $ do
        let exts = [if e == "-XDataKinds" then "-XNoDataKinds" else e | e <- ghcExts]
        (code, _, err) <-
          readProcessWithExitCode "cabal" (["exec", "-v0", "--", "ghc", "-fno-code"] <> exts <> ["test/pass/NoDataKinds.hs"]) ""
        (code, err) `shouldBe` (ExitSuccess, "")

    describe "JSON" $ do
      it "decodes an encoded build unchanged" $
        eitherDecode (encode quickStart) `shouldBe` Right quickStart
      forM_ ["simple", "complex", "nested"] $ \name ->
        it ("round-trips test/data/" <> name <> ".maxpat") $ do
          raw <- BL.readFile ("test/data/" <> name <> ".maxpat")
          let original = eitherDecode raw :: Either String Value
              viaModel = toJSON <$> (eitherDecode raw :: Either String MaxPat)
          fmap asDoubles viaModel `shouldBe` fmap asDoubles original

    describe "py2max bridge" $ do
      it "splits HS2MAX_PY2MAX on spaces outside quotes" $
        Py.splitCommand "  uv run --project \"/a b/py2max\" 'x y'z  "
          `shouldBe` ["uv", "run", "--project", "/a b/py2max", "x yz"]
      py <- runIO (fmap (Py.Py2Max . Py.splitCommand) <$> lookupEnv "HS2MAX_PY2MAX")
      let needPy act = maybe (pendingWith "set HS2MAX_PY2MAX (make test does)") act py
      it "lays out, validates and renders a typed patch" $ needPy $ \p -> do
        let tmp = outDir
        createDirectoryIfMissing True tmp
        let pat = tmp </> "hs2max-spec.maxpat"
        Py.save p (Just "topdown") pat quickStart
        Py.validate p pat >>= (`shouldSatisfy` either (const False) ("All checks passed" `isPrefixOf`))
        Right laidOut <- loadPatch pat
        map boxText (boxes laidOut) `shouldBe` map boxText (boxes quickStart)
        lines' laidOut `shouldBe` lines' quickStart
        Py.preview p pat (tmp </> "hs2max-spec.svg")
      it "writes a Max for Live device" $ needPy $ \p -> do
        let tmp = outDir
        createDirectoryIfMissing True tmp
        let dev = tmp </> "hs2max-spec.amxd"
        Py.save p Nothing dev quickStart
        header <- BL.take 4 <$> BL.readFile dev
        header `shouldBe` "ampf"
  where
    isSuffix suf s = reverse suf `isPrefixOf` reverse s

-- | Max reads numbers as doubles, and 'Rect' stores them as 'Double', so
-- 79.882355000000004 re-encodes as 79.882355: same double, other digits.
asDoubles :: Value -> Value
asDoubles = \case
  Number n -> Number (realToFrac (toRealFloat n :: Double))
  Object o -> Object (fmap asDoubles o)
  Array a -> Array (fmap asDoubles a)
  v -> v

-- | Where tests write files; kept out of the source tree.
outDir :: FilePath
outDir = "build/out"
