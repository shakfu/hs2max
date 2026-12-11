-- | A JSON value and its encoder: enough to write a .maxpat file.
module Hs2Max.Lite.Json
  ( Json (..)
  , encode
  ) where

import Data.Char (ord)
import Data.String (IsString (..))
import Numeric (showHex)

data Json
  = JNull
  | JBool Bool
  | JInt Integer
  | JNum Double
  | JStr String
  | JArr [Json]
  | JObj [(String, Json)]
  deriving (Eq, Show)

-- | Literals only, so attributes read as @("fontsize", 14)@.
instance Num Json where
  fromInteger = JInt
  negate (JInt n) = JInt (negate n)
  negate (JNum d) = JNum (negate d)
  negate _ = noArith
  _ + _ = noArith
  _ * _ = noArith
  abs _ = noArith
  signum _ = noArith

instance Fractional Json where
  fromRational = JNum . fromRational
  _ / _ = noArith

instance IsString Json where
  fromString = JStr

noArith :: a
noArith = error "Hs2Max.Lite.Json: arithmetic is not supported; Num exists for literals"

encode :: Json -> String
encode v = go v ""
  where
    go JNull = showString "null"
    go (JBool b) = showString (if b then "true" else "false")
    go (JInt n) = shows n
    go (JNum d)
      | isNaN d || isInfinite d = showString "null"
      | otherwise = shows d
    go (JStr s) = str s
    go (JArr xs) = showChar '[' . commas (map go xs) . showChar ']'
    go (JObj kvs) = showChar '{' . commas [str k . showChar ':' . go x | (k, x) <- kvs] . showChar '}'
    commas [] = id
    commas (x : xs) = x . foldr (\y acc -> showChar ',' . y . acc) id xs
    str s = showChar '"' . foldr (\c acc -> esc c . acc) id s . showChar '"'
    esc '"' = showString "\\\""
    esc '\\' = showString "\\\\"
    esc '\n' = showString "\\n"
    esc '\r' = showString "\\r"
    esc '\t' = showString "\\t"
    esc c
      | ord c < 0x20 = showString "\\u" . showString (pad4 (showHex (ord c) ""))
      | otherwise = showChar c
    pad4 h = replicate (4 - length h) '0' ++ h
