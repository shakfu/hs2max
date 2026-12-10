-- | Must not compile: a subpatcher exports a box of the outer patcher.
module Main (main) where

import MaxGen.Lite
import qualified MaxGen.Lite.Objects as O

bad :: Patch s ()
bad = do
  outer <- O.cycle_ []
  _ <- subpatcher "fx" [Signal] (\_ -> pure [out 0 outer])
  pure ()

main :: IO ()
main = pure ()
