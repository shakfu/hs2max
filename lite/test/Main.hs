{-# LANGUAGE OverloadedStrings, RankNTypes #-}

-- | hs2max-lite tests. Only base, so GHC and MicroHs both run them.
module Main (main) where

import Data.IORef
import Data.List (isInfixOf)
import Hs2Max.Lite
import Hs2Max.Lite.Json
import qualified Hs2Max.Lite.Dsp as D
import qualified Hs2Max.Lite.Objects as O
import qualified Hs2Max.Lite.Signal as S
import System.Exit (exitFailure)

errorsOf :: (forall s. Patch s ()) -> [String]
errorsOf p = either id (const []) (build p)

jsonOf :: (forall s. Patch s ()) -> String
jsonOf p = either (error . unlines) (\(MaxPat j) -> encode j) (build p)

synth :: Patch s ()
synth = do
  on <- O.toggle []
  tick <- O.metro [250]
  notes <- O.random [12]
  pitch <- O.mtof []
  osc <- O.cycle_ []
  out' <- O.ezdac_ []
  on ~> tick
  tick ~> notes
  notes ~> pitch
  pitch ~> osc
  osc ~> out'
  osc ~> inl 1 out'

-- | Count of non-overlapping occurrences.
count :: String -> String -> Int
count needle = go
  where
    n = length needle
    go [] = 0
    go s@(_ : rest)
      | take n s == needle = 1 + go (drop n s)
      | otherwise = go rest

-- | @f@ applied 64 times, each result used twice by the next.
deep :: (S.Sig -> S.Sig) -> S.Sig -> S.Sig
deep f x = iterate f x !! 64

tests :: [(String, Bool)]
tests =
  [ ( "bang into a signal inlet"
    , errorsOf (do m <- O.metro []; c <- O.cycle_ []; m ~> c)
        == ["Cannot connect metro outlet 0 (Bang) to cycle~ inlet 0: it rejects Bang"]
    )
  , ( "missing outlet"
    , errorsOf (do m <- O.metro []; p <- O.print []; out 1 m ~> p)
        == ["metro has no outlet 1 (it has 1)"]
    )
  , ( "missing inlet"
    , errorsOf (do c <- O.cycle_ []; d <- dac [1, 2]; c ~> inl 2 d)
        == ["dac~ has no inlet 2 (it has 2)"]
    )
  , ( "box without outlets"
    , errorsOf (do e <- O.ezdac_ []; p <- O.print []; e ~> p)
        == ["ezdac~ has no outlet 0 (it has 0)"]
    )
  , ( "trigger outlet kinds follow arguments"
    , errorsOf (do t <- trigger [TInt, TBang]; c <- O.cycle_ []; out 0 t ~> c; out 1 t ~> c)
        == ["Cannot connect trigger outlet 1 (Bang) to cycle~ inlet 0: it rejects Bang"]
    )
  , ("empty trigger", errorsOf (() <$ trigger []) == ["trigger needs at least one argument"])
  , ("empty raw", errorsOf (() <$ raw 1 1 "") == ["raw: empty object text"])
  , ("gate 0", errorsOf (() <$ gate 0) == ["gate needs at least 1 outlet, got 0"])
  , ( "all errors in order"
    , length (errorsOf (do m <- O.metro []; c <- O.cycle_ []; m ~> c; out 3 m ~> c)) == 2
    )
  , ("synth builds", null (errorsOf synth))
  , ("synth has 6 boxes", count "\"box\":" (jsonOf synth) == 6)
  , ("synth has 6 cords", count "\"patchline\":" (jsonOf synth) == 6)
  , ( "parallel cords get an order"
    , "\"order\":1" `isInfixOf` jsonOf (do m <- O.metro []; p <- O.print []; m ~> p; m ~> p)
    )
  , ( "cord order counts per pair of boxes"
    , let j = jsonOf (do m <- O.metro []; p <- O.print []; q <- O.print []; m ~> p; m ~> q; m ~> p)
       in (count "\"order\":0" j, count "\"order\":1" j) == (2, 1)
    )
  , ( "subpatcher signal inlet rejects bang"
    , errorsOf (do m <- O.metro []; fx <- subpatcher "fx" [Signal] fxBody; m ~> fx)
        == ["Cannot connect metro outlet 0 (Bang) to fx inlet 0: it rejects Bang"]
    )
  , ( "subpatcher exports the inner outlet kind"
    , fmap specOuts (specOfSub "fx" [Signal] fxBody) == Just [Signal]
    )
  , ( "subpatcher reports inner errors"
    , errorsOf (() <$ subpatcher "bad" [Bang] (\[i] -> do c <- O.cycle_ []; i ~> c; pure []))
        == ["p bad: Cannot connect inlet outlet 0 (Bang) to cycle~ inlet 0: it rejects Bang"]
    )
  , ("subpatcher holds a patcher", count "\"patcher\":" (jsonOf (() <$ subpatcher "fx" [Signal] fxBody)) == 2)
  , ("873 objects", length O.specs == 873)
  , ("metro spec", specOf O.metro == Spec "metro" [[], []] [Bang])
  , ("atoms", jsonOf (() <$ O.print ["a b", 1, 2.5, "x;y"]) `contains` "print \\\"a b\\\" 1 2.5 x\\\\;y")
  , ("props override", jsonOf (do t <- O.toggle [("outlettype", JArr [])]; props t [("fontsize", 14)]) `contains` "\"fontsize\":14")
  , ("json escapes", encode (JStr "a\"\\\n\1") == "\"a\\\"\\\\\\n\\u0001\"")
  , ( "gen writes one statement per operation"
    , jsonOf (() <$ gen 1 (\[x] -> [S.cycle x * 0.2])) `contains` "v1 = cycle(in1);\\r\\nv3 = v1 * 0.2;\\r\\nout1 = v3;\\r\\n"
    )
  , ( "a slide inside a loop reads its own history"
    , let code = jsonOf (() <$ gen 1 (\[x] -> [S.feedback (\y -> y * 0.5 + S.slide 2 2 x)]))
       in all (code `contains`) ["v2 = h1 * 0.5;", "v5 = in1 - h2;", "h2 = v13;", "h1 = v14;"]
    )
  , ( "msp builds boxes, constants as arguments"
    , jsonOf (() <$ msp "m" 1 (\[x] -> [S.cycle 440 * 0.5 + x])) `contains` "\"text\":\"cycle~ 440\""
    )
  , ( "msp rejects a loop"
    , errorsOf (() <$ msp "m" 1 (\[x] -> [S.feedback (\y -> x + y)]))
        == ["msp m: feedback needs gen; MSP cannot loop within a signal vector"]
    )
  , ( "bad expressions are build errors"
    , errorsOf (() <$ gen 1 (\[x] -> [S.feedbackN 0 (\y -> x + y), S.delay (-1) x, signum x]))
        == [ "gen~: feedbackN: a loop needs a delay of at least 1, got 0"
           , "gen~: delay: negative delay -1"
           , "gen~: signum has no MSP object"
           ]
    )
  , ( "an infinite or NaN constant is a build error"
    , map (\c -> errorsOf (() <$ gen 1 (\[x] -> [x * realToFrac c, S.biquad c 0 0 0 0 x]))) [1 / 0, 0 / 0 :: Double]
        == replicate 2 ["gen~: a constant is infinite or not a number"]
    )
  , ( "a filter with Q 0 is a build error"
    , errorsOf (() <$ gen 1 (\[x] -> [D.lowpass 100 0 x])) == ["gen~: a constant is infinite or not a number"]
    )
  , ( "onePole is a slide~ in msp"
    , null (errorsOf (() <$ msp "m" 1 (\[x] -> [D.onePole 800 x])))
        && count "\"text\":\"slide~" (jsonOf (() <$ msp "m" 1 (\[x] -> [D.onePole 800 x]))) == 1
    )
  , ( "feedbacks shares its loops between outputs"
    , let code = jsonOf (() <$ gen 1 (\[x] -> S.feedbacks [1, 4] (\[a, b] -> ([x + b * 0.5, a], [a - b, a + b]))))
       in (count "History " code, count "Delay " code, count " * " code) == (1, 1, 1)
    )
  , ( "feedbacks reports its errors"
    , errorsOf (() <$ gen 1 (\[x] -> S.feedbacks [1, 1] (\_ -> ([x], [x])) ++ S.feedbacks [0] (\ys -> (ys, ys)) ++ S.feedbacks [1] (\_ -> ([signum x], [x])) ++ [asin x]))
        == [ "gen~: feedbacks: 2 delays but 1 next values"
           , "gen~: feedbacks: a loop needs a delay of at least 1, got 0"
           , "gen~: signum has no MSP object"
           , "gen~: asin of a signal is not supported"
           ]
    )
  , ( "a sweepable filter builds"
    , null (errorsOf (() <$ gen 2 (\[x, f] -> [D.low (D.svf f 2 (D.saw x)) * D.adsr 1 2 0.5 3 x])))
    )
  , ( "msp rejects a helper that loops"
    , errorsOf (() <$ msp "m" 2 (\[t, x] -> [D.hold t x]))
        == ["msp m: feedback needs gen; MSP cannot loop within a signal vector"]
    )
  -- 64 nodes, but a tree of 2^64: these finish only if every pass follows sharing.
  , ( "gen compiles a value shared 64 levels deep once per node"
    , count " + " (jsonOf (() <$ gen 1 (\[x] -> [deep (\v -> v + v) x]))) == 64
    )
  , ( "gen compiles a shared value inside a loop once per node"
    , let code = jsonOf (() <$ gen 1 (\[x] -> [S.feedback (\y -> deep (\v -> v + v * y) x)]))
       in (count " + " code, count " * " code) == (64, 64)
    )
  , ( "gen lowering keeps sharing"
    , count "phasor(" (jsonOf (() <$ gen 1 (\[x] -> [deep (\v -> S.phasor v + v) x]))) == 64
    )
  , ( "msp builds a value shared 64 levels deep once per node"
    , count "\"text\":\"+~\"" (jsonOf (() <$ msp "m" 1 (\[x] -> [deep (\v -> v + v) x]))) == 64
    )
  , ( "an error in a shared value is reported once"
    , errorsOf (() <$ gen 1 (\[x] -> [deep (\v -> v + v) (signum x)])) == ["gen~: signum has no MSP object"]
    )
  , ( "gen writes comparisons and switch as functions"
    , jsonOf (() <$ gen 1 (\[x] -> [S.switch (S.gt x 0) (S.lt x 1) (S.eq x 2)]))
        `contains` "v2 = gt(in1, 0);\\r\\nv4 = lt(in1, 1);\\r\\nv6 = eq(in1, 2);\\r\\nv7 = switch(v2, v4, v6);"
    )
  , ( "msp runs switch as selector~ 2"
    , let j = jsonOf (() <$ msp "m" 1 (\[x] -> [S.switch x 1 (-1)]))
       in all (\t -> j `contains` ("\"text\":\"" ++ t ++ "\"")) ["!=~ 0", "!-~ 2", "selector~ 2", "sig~ 1", "sig~ -1"]
    )
  , ( "gen folds x + 0, x - 0, x * 1 and x / 1"
    , jsonOf (() <$ gen 1 (\[x] -> [(1 * (0 + x) - 0) / 1 * 1])) `contains` "\"code\":\"out1 = in1;\\r\\n\""
    )
  , ( "msp builds no box for x * 1 + 0"
    , count "\"box\":" (jsonOf (() <$ msp "m" 1 (\[x] -> [x * 1 + 0]))) == 3
    )
  , ( "an msp box is wired like an object"
    , errorsOf (do m <- O.metro []; v <- msp "v" 1 (\[x] -> [x]); m ~> v)
        == ["Cannot connect metro outlet 0 (Bang) to v inlet 0: it rejects Bang"]
    )
  ]
  where
    contains = flip isInfixOf
    fxBody :: [Out t] -> Patch t [Out t]
    fxBody [i] = do
      g <- O.times_ [0.5]
      i ~> g
      pure [out 0 g]
    fxBody _ = pure []

-- | The spec of a subpatcher, built inside a throwaway patch.
specOfSub :: String -> [Msg] -> (forall t. [Out t] -> Patch t [Out t]) -> Maybe Spec
specOfSub name kinds body = Just (specOf (\_ -> subpatcher name kinds body))

main :: IO ()
main = do
  failed <- newIORef (0 :: Int)
  mapM_
    ( \(name, ok) ->
        if ok
          then putStrLn ("ok   " ++ name)
          else putStrLn ("FAIL " ++ name) >> modifyIORef failed (+ 1)
    )
    tests
  n <- readIORef failed
  putStrLn (show (length tests - n) ++ "/" ++ show (length tests) ++ " passed")
  if n > 0 then exitFailure else pure ()
