-- Compiled without DataKinds: SigS, Mono and Stereo stand in for promoted types.
module Case where

import MaxGen
import MaxGen.Signal qualified as S

tone :: SigS l -> SigS l
tone f = S.cycle f * 0.2

ok :: MaxPat
ok = build $ do
  _ <- gen @Mono $ \(f :& HNil) -> tone f :& HNil
  _ <- gen @Stereo $ \(a :& b :& HNil) -> a * b :& a + b :& HNil
  pure ()
