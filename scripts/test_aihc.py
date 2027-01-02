"""Test hs2max and hs2max-lite as aihc compiles them.

Usage: python3 scripts/test_aihc.py [AIHC]   (from the repository root)

- spec and lite-spec, built by aihc, pass. spec also runs GHC through cabal.
- aihc rejects each test/fail case with the error in FAULTS, and accepts the
  case with only its fault corrected, so the fault is what it rejects.

The projects are generated in build/aihc-test: `aihc test` would write the
test dependencies to the repository's aihc.lock.
"""
import subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

AIHC = sys.argv[1] if len(sys.argv) > 1 else "aihc"
ROOT = Path.cwd()
OUT = ROOT / "build/aihc-test"

# case: (fault, correction, text in aihc 1.4.1's error). The "has no inlet"
# and "has no outlet" errors are unevaluated TypeErrors; GHC prints them.
FAULTS = {
    "BangIntoSignal": ("O.metro [500]", "O.cycle_ []", "Cannot connect metro outlet 0 ('Bang) to cycle~ inlet 0: it rejects 'Bang"),
    "EmptyTrigger": ("trigger HNil", "trigger (TBang :& HNil)", "with '[]"),
    "LoopHelperInMsp": ('msp @"sh" ', "gen ", "unsolved constraint DspLoop (Sig 'NoLoop"),
    "MspFeedback": ('msp @"lp" ', "gen ", "could not match 'NoLoop with 'Loop"),
    "NoOutlets": ("O.ezdac_ []", "O.metro [500]", 'unsolved constraint KnownMsg (SKind (Node s "ezdac~"'),
    "NoSuchInlet": ("inl @2", "inl @1", "has no inlet"),
    "NoSuchOutlet": ("out @1", "out @0", "has no outlet"),
    "ScopeEscape": ("Export outer", "Export g", "could not match t with s"),
    "SubpatcherInlet": ("O.metro [500]", "O.cycle_ []", "Cannot connect metro outlet 0 ('Bang) to fx inlet 0: it rejects 'Bang"),
    "SubpatcherInletKind": ("'MInt", "'MFloat", "Cannot connect flonum outlet 0 ('MFloat) to fx inlet 0: it rejects 'MFloat"),
    "TriggerBang": ("out @1", "out @0", "Cannot connect trigger outlet 1 ('Bang) to cycle~ inlet 0: it rejects 'Bang"),
    "UiArguments": ("O.toggle [1]", "O.toggle []", "unsolved constraint Num"),
}
LITE_FAULT = ("\\_ -> pure [out 0 outer]", "\\_ -> O.cycle_ [] >>= \\g -> pure [out 0 g]", "could not match t with s")

EXTS = "OverloadedStrings, LambdaCase, DerivingStrategies, DataKinds, MonoLocalBinds"
FULL = f"  default-language: GHC2021\n  default-extensions: {EXTS}\n  build-depends: base, hs2max\n"
LITE = "  default-language: Haskell2010\n  build-depends: base, hs2max-lite\n"
SPEC = (f"  default-language: GHC2021\n  default-extensions: {EXTS}\n  other-modules: DspSpec, LiteSpec, SignalSpec, SimSpec\n"
        "  build-depends: base, aeson, containers, text, bytestring, hs2max, hs2max-lite, hspec, QuickCheck, scientific, directory, filepath, process\n")


def project(name, exes):
    """Write a package. exes: name -> (stanza, source dir or {file: text})."""
    d = OUT / name
    d.mkdir(parents=True, exist_ok=True)
    (d / "cabal.project").write_text("packages: . ../../.. ../../../lite\n")
    cabal = f"cabal-version: 3.0\nname: aihc-{name}\nversion: 0\nbuild-type: Simple\n"
    for exe, (stanza, src) in exes.items():
        if isinstance(src, dict):
            (d / exe).mkdir(exist_ok=True)
            for f, text in src.items():
                (d / exe / f).write_text(text)
            src = exe
        main = "Spec.hs" if exe == "spec" else "Main.hs"
        cabal += f"executable {exe}\n  main-is: {main}\n  hs-source-dirs: {src}\n{stanza}"
    (d / f"aihc-{name}.cabal").write_text(cabal)
    return d


def run(cmd, cwd):
    p = subprocess.run([str(c) for c in cmd], cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
    return p.returncode, p.stdout


def build(d, exe, *flags):
    return run([AIHC, "build", ".", "--executable", exe, "--build-root", f"target/{exe}", "-o", "bin", *flags], d)


def accepts(d, exe):
    code, out = build(d, exe)
    return f"aihc accepts {exe}", code == 0, out


def rejects(d, exe, expect):
    # --locked: parallel builds must not rewrite the lock accepts() wrote.
    code, out = build(d, exe, "--locked")
    return f"aihc rejects {exe}", code != 0 and expect in out, f"expected an error with: {expect}\n{out}"


def suite(d, exe):
    code, out = build(d, exe)
    if code == 0:
        code, out = run([d / "bin" / exe], ROOT)
    return f"{exe} built by aihc passes", code == 0, out


def correct(text, old, new, name):
    assert text.count(old) == 1, f"{name}: the fault {old!r} must occur once"
    return text.replace(old, new)


def main():
    cases = {p.stem: p.read_text() for p in sorted(Path("test/fail").glob("*.hs"))}
    assert cases.keys() == FAULTS.keys(), f"FAULTS and test/fail differ: {sorted(cases.keys() ^ FAULTS.keys())}"
    main_hs = "module Main (main) where\nimport Case ()\nmain :: IO ()\nmain = pure ()\n"
    full = "  other-modules: Case\n" + FULL
    valid = {n: correct(s, *FAULTS[n][:2], n).replace("module Case", f"module {n}") for n, s in cases.items()}
    exes = {"corrected": (f"  other-modules: {', '.join(valid)}\n" + FULL,
                          {**{f"{n}.hs": s for n, s in valid.items()},
                           "Main.hs": "module Main (main) where\n" + "".join(f"import {n} ()\n" for n in valid) + "main :: IO ()\nmain = pure ()\n"}),
            "NoDataKinds": (full.replace("DataKinds", "NoDataKinds"),
                            {"Case.hs": Path("test/pass/NoDataKinds.hs").read_text(), "Main.hs": main_hs})}
    exes.update({n: (full, {"Case.hs": s, "Main.hs": main_hs}) for n, s in cases.items()})
    hs = project("cases", exes)
    escape = Path("lite/test/fail/ScopeEscape.hs").read_text()
    lite = project("lite", {"lite-spec": (LITE, "../../../lite/test"),
                            "lite-corrected": (LITE, {"Main.hs": correct(escape, *LITE_FAULT[:2], "lite ScopeEscape")}),
                            "LiteScopeEscape": (LITE, {"Main.hs": escape})})
    spec = project("spec", {"spec": (SPEC, "../../../test")})

    def full_cases():
        yield accepts(hs, "corrected")
        yield accepts(hs, "NoDataKinds")
        with ThreadPoolExecutor(3) as pool:
            yield from pool.map(lambda n: rejects(hs, n, FAULTS[n][2]), cases)

    def lite_cases():
        yield accepts(lite, "lite-corrected")
        yield rejects(lite, "LiteScopeEscape", LITE_FAULT[2])
        yield suite(lite, "lite-spec")

    failed = 0
    with ThreadPoolExecutor(3) as pool:
        jobs = [pool.submit(lambda f=f: list(f())) for f in (full_cases, lite_cases, lambda: [suite(spec, "spec")])]
        for job in jobs:
            for what, ok, log in job.result():
                print("ok  " if ok else "FAIL", what, flush=True)
                if not ok:
                    failed += 1
                    print(log[-4000:])
    print(f"{failed} failed" if failed else "all passed")
    return bool(failed)


if __name__ == "__main__":
    sys.exit(main())
