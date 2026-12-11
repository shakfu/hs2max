"""Report on a native maxgen-lite binary: size, linked libraries, timings.

Usage: python3 -I scripts/dist_lite_report.py BINARY DEMO.hs

Runs BINARY in an empty directory with a minimal environment (no MHSDIR, no
mcabal on PATH), so a pass shows the binary needs no other files. Exits 1 if
the demo prints anything, or if a type error does not print and exit 1.
"""
import json, os, platform, resource, shutil, statistics, subprocess, sys, tempfile, time

binary, demo = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
RUNS = 5


def timed(args, cwd, env):
    t = time.perf_counter()
    p = subprocess.run(args, cwd=cwd, env=env, capture_output=True, text=True)
    return time.perf_counter() - t, p


def libs():
    tool = ["otool", "-L"] if platform.system() == "Darwin" else ["ldd"]
    if not shutil.which(tool[0]):
        return ["(no " + tool[0] + ")"]
    p = subprocess.run(tool + [binary], capture_output=True, text=True)
    out = p.stdout + p.stderr  # ldd on a static binary: "not a dynamic executable"
    return [l.strip() for l in out.splitlines()[1 if tool[0] == "otool" else 0:] if l.strip()]


with tempfile.TemporaryDirectory() as tmp:
    home = os.path.join(tmp, "home")
    work = os.path.join(tmp, "work")
    os.makedirs(home)
    os.makedirs(os.path.join(work, "build", "out"))
    shutil.copy(demo, os.path.join(work, "Main.hs"))
    env = {"PATH": "/usr/bin:/bin", "HOME": home}

    # The first exec of a new binary includes the OS's one-time check of it.
    t_first, p = timed([binary, "--version"], work, env)
    if p.returncode != 0:
        sys.exit(f"--version failed ({p.returncode}): {p.stderr}")
    version = p.stdout.strip()
    t_ver, _ = timed([binary, "--version"], work, env)

    times = []
    for _ in range(RUNS):
        t, p = timed([binary, "-r", "Main.hs"], work, env)
        if p.returncode != 0:
            sys.exit(f"-r Main.hs failed ({p.returncode}):\n{p.stdout}{p.stderr}")
        times.append(t)
    patch = json.load(open(os.path.join(work, "build", "out", "lite-synth.maxpat")))
    open(os.path.join(work, "Bad.hs"), "w").write('module Main (main) where\nmain :: IO ()\nmain = putStrLn (1 :: Int)\n')
    _, bad = timed([binary, "-r", "Bad.hs"], work, env)
    # The demo prints nothing on success: any output is noise a user would see.
    noise = [l for l in (p.stdout + p.stderr).splitlines() if l.strip()]
    rss = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss  # bytes on macOS, KiB on Linux
    rss_mib = rss / 2**20 if platform.system() == "Darwin" else rss / 2**10

size = os.path.getsize(binary)
print(f"binary:    {binary}")
print(f"version:   {version}")
print(f"size:      {size} bytes ({size / 2**20:.1f} MiB)")
print("links:     " + "\n           ".join(libs()))
print(f"--version: first exec {t_first * 1000:.0f} ms, then {t_ver * 1000:.0f} ms")
print(f"demo:      median of {RUNS} {statistics.median(times) * 1000:.0f} ms"
      f" (compile + run, {len(patch['patcher']['boxes'])} boxes)")
print(f"peak RSS:  {rss_mib:.0f} MiB")
if noise:
    print("output:    " + "\n           ".join(noise))
    sys.exit("the demo printed output; a user would see it")
if bad.returncode != 1 or "error" not in bad.stdout + bad.stderr:
    sys.exit(f"a type error gave exit {bad.returncode} and output:\n{bad.stdout}{bad.stderr}")
print("errors:    a type error prints and exits 1")
