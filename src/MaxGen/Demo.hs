-- | The demo patch (@make demo@, README "Signal expressions"). The test suite
-- checks the README against this module.
module MaxGen.Demo (voice, smooth, synth) where

import MaxGen
import MaxGen.Objects qualified as O
import MaxGen.Signal qualified as S

-- Two detuned oscillators, soft-clipped. Usable in either backend.
voice :: Sig l 'Signal -> Sig l 'Signal
voice f = S.tanh ((S.cycle f + S.cycle (f * 1.005)) * 0.4)

-- One-pole lowpass: a one-sample loop, so gen~ only.
smooth :: Sig 'Loop 'Signal -> Sig 'Loop 'Signal
smooth x = feedback (\y -> x * 0.1 + y * 0.9)

synth :: Patch s ()
synth = do
  pitch <- O.toggle [] >- O.metro [250] >- O.random [12] >- O.plus [60] >- O.mtof []
  left <- gen @'[ 'Signal] $ \(f :& HNil) -> smooth (voice f) :& HNil
  right <- msp @"voice" @'[ 'Signal] $ \(f :& HNil) -> voice (f * 0.5) :& HNil
  speakers <- O.ezdac_ []
  pitch ~> left
  pitch ~> right
  left ~> speakers
  right ~> inl @1 speakers
