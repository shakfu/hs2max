#!/bin/sh
# Replace vendor/MicroHs and vendor/ghc-compat.
# Usage: scripts/vendor.sh [MICROHS_REF [GHC_COMPAT_VERSION]]
# Defaults: the commit in vendor/MicroHs.ref, the version in
# vendor/ghc-compat.version. mcabal needs ghc-compat for every package.
#
# Leaves out MicroHs's tests, benchmarks, boards and web-mhs: building mhs,
# mcabal and the web compiler does not use them. Applies
# vendor/patches/microhs-*.patch and regenerates generated/mhs.c from the
# patched source, since bin/mhs is built from that file, not from src.
set -eu
cd "$(dirname "$0")/.."
ROOT=$(pwd)
REF=${1:-$(cat vendor/MicroHs.ref)}
GCV=${2:-$(cat vendor/ghc-compat.version)}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

git -C "$TMP" init -q
git -C "$TMP" fetch -q --depth 1 https://github.com/augustss/MicroHs "$REF"
REF=$(git -C "$TMP" rev-parse FETCH_HEAD)
rm -rf vendor/MicroHs
mkdir -p vendor/MicroHs
git -C "$TMP" archive FETCH_HEAD -- . ':!tests' ':!benchmarks' ':!boards' ':!web-mhs' | tar -x -C vendor/MicroHs
# MicroHs tracks generated/base.pkg although its .gitignore has *.pkg; keep
# it visible to git here. mhs.conf is written by make.
printf '\n# added by maxgen scripts/vendor.sh\n!generated/base.pkg\n/mhs.conf\n' >> vendor/MicroHs/.gitignore
echo "$REF" > vendor/MicroHs.ref

for p in vendor/patches/microhs-*.patch; do
  patch -s -p1 -d vendor/MicroHs < "$p"
done
# Build the unpatched bootstrap in a copy, then compile the patched source.
cp -R vendor/MicroHs "$TMP/build"
make -s -C "$TMP/build" bin/mhs
(cd "$TMP/build" && MHSDIR=. bin/mhs -z -i -imhs -isrc -ilib -ilib/libmhs MicroHs.Main -o"$ROOT/vendor/MicroHs/generated/mhs.c")

curl -fsSL "https://hackage.haskell.org/package/ghc-compat-$GCV/ghc-compat-$GCV.tar.gz" -o "$TMP/gc.tar.gz"
rm -rf vendor/ghc-compat
mkdir -p vendor/ghc-compat
tar -xzf "$TMP/gc.tar.gz" -C vendor/ghc-compat --strip-components 1
echo "$GCV" > vendor/ghc-compat.version

echo "vendored MicroHs $REF, ghc-compat $GCV"
