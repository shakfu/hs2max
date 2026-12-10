"""Smallest MicroHs heap (cells) that compiles and runs patches of growing size.

Usage: python3 -I scripts/heap_scale.py BINARY WORKDIR

BINARY is build/dist/maxgen-lite (make dist-lite). Results and the heap
choice they support: docs/dev/native-lite-heap.md.
"""
import os, subprocess, sys, time

binary, work = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
os.makedirs(work, exist_ok=True)

HEAD = """module Main (main) where
import MaxGen.Lite
import qualified MaxGen.Lite.Objects as O
import qualified MaxGen.Lite.Signal as S
import Control.Monad (foldM)
import System.Exit (exitFailure)
main :: IO ()
main = either (\\es -> mapM_ putStrLn es >> exitFailure) (writeMaxPat "p.maxpat") (build patch)
patch :: Patch s ()
patch = do
"""


def written(n):  # n boxes, each on its own lines: source grows with n
    body = ["  b0 <- O.toggle []"]
    for k in range(1, n):
        body += [f"  b{k} <- O.plus [{k}]", f"  b{k-1} ~> b{k}"]
    return HEAD + "\n".join(body) + "\n"


def split(n, k=50):  # like written, in do-blocks of k boxes chained by their ends
    parts = []
    for j in range(0, n, k):
        body = [f"  b{j} <- O.plus [{j}]", f"  a ~> b{j}"]
        for i in range(j + 1, min(j + k, n)):
            body += [f"  b{i} <- O.plus [{i}]", f"  b{i-1} ~> b{i}"]
        body.append(f"  pure b{min(j + k, n) - 1}")
        parts.append(f"part{j} :: Node s -> Patch s (Node s)\npart{j} a = do\n" + "\n".join(body))
    chain = " >>= ".join(["O.toggle []"] + [f"part{j}" for j in range(0, n, k)])
    return HEAD + f"  _ <- {chain}\n  pure ()\n" + "\n".join(parts) + "\n"


def looped(n):  # n boxes from a 3-line loop: only the built patch grows
    return HEAD + (f"  t <- O.toggle []\n"
                   f"  _ <- foldM (\\a k -> do {{ b <- O.plus [fromIntegral k]; a ~> b; pure b }}) t [1 .. {n - 1} :: Int]\n"
                   f"  pure ()\n")


def signal(n):  # one gen~ box whose expression has n cycle terms
    terms = " + ".join(f"S.cycle (f * {1 + k / 1000})" for k in range(n))
    return HEAD + f"  _ <- gen 1 (\\[f] -> [{terms}])\n  pure ()\n"


def ok(src, cells):
    open(os.path.join(work, "Main.hs"), "w").write(src)
    t = time.perf_counter()
    p = subprocess.run([binary, "+RTS", f"-H{cells}", "-RTS", "-r", "Main.hs"], cwd=work, capture_output=True, text=True)
    dt = time.perf_counter() - t
    if p.returncode != 0 and "heap exhausted" not in p.stderr + p.stdout:
        sys.exit(f"unexpected failure:\n{p.stdout}{p.stderr}")
    return p.returncode == 0, dt


def min_heap(src, step=250_000):
    lo, hi = 0, 20_000_000 // step  # in steps
    while hi - lo > 1:
        mid = (lo + hi) // 2
        if ok(src, mid * step)[0]:
            hi = mid
        else:
            lo = mid
    return hi * step


print(f"{'shape':8} {'n':>5} {'src lines':>9} {'min heap (M cells)':>18} {'time @10M (ms)':>14}")
# written: one do-block, compile time ~n^2.7 (500 boxes: 219 s per probe).
for name, f, ns in [("written", written, [10, 100]),
                    ("split", split, [100, 500, 1000]),
                    ("looped", looped, [10, 100, 1000, 5000]),
                    ("signal", signal, [1, 10, 50, 200])]:
    for n in ns:
        src = f(n)
        h = min_heap(src)
        good, dt = ok(src, 10_000_000)
        print(f"{name:8} {n:>5} {src.count(chr(10)):>9} {h / 1e6:>18.2f} {(f'{dt * 1000:.0f}' if good else 'exhausted'):>14}", flush=True)
