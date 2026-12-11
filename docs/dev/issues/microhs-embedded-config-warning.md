# MicroHs: a binary built with `--embed-packages` warns about `mhs.conf` on every run

Upstream: MicroHs (https://github.com/augustss/MicroHs). Draft, not filed.

Version: MicroHs 0.17.8.0, commit `36905b932e77650309fefd09f3b1caef0e43316b`.

## Reproduction

Build an `mhs` with its packages embedded and run it outside the MicroHs
tree. The warning was seen with maxgen's `make dist-lite` build
(`--embed-packages base:ghc-compat:maxgen-lite`). The `base`-only commands
below are a reduced form of that build and have not been run:

```text
mhs -z -i -imhs -isrc MicroHs.Main --embed-packages base -omhs-embed.c
cc -O3 -Isrc/runtime -Isrc/runtime/unix src/runtime/main.c src/runtime/eval.c mhs-embed.c -lm -o mhs-embed
cd /tmp && /path/to/mhs-embed -r Hello.hs
```

Each run prints this to stdout, whether or not the program compiles:

```text
Warning: cannot find config file: <dir of binary>/../mhs-0.17.8.0/packages/MicroHs-0.17.8.0/data/mhs.conf
```

## Cause

`main` calls `readConfig` on every non-interactive run
(`src/MicroHs/Main.hs`). `readConfig` warns when `mhsdir </> "mhs.conf"`
does not exist. An embedded binary has no `mhsdir`, and `-r` needs no C
target from the config.

## Suggested fix

Either of:

- Skip the warning when packages are embedded, or when `-r` is given.
- Print it to stderr. On stdout it mixes with the program's output.

## Workaround

`-q` suppresses the warning. It keeps compile errors and the program's
output. The maxgen-lite release binary passes `-q` (`lite/dist/LiteMain.hs`).
