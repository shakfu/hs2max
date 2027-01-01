.PHONY: build build-aihc test test-aihc test-mhs demo demo-lite examples-lite hs2max-lite check-lite web test-player test-page test-web serve-web probe probe-fixture probe-vectors player-probe player-probe-fixture gen

# py2max checkout: generates bindings, and runs layout/validation in tests.
PY2MAX ?= $(HOME)/projects/personal/py2max
export HS2MAX_PY2MAX ?= uv run --project "$(PY2MAX)" py2max

build:
	cabal build all

# Build the executables with aihc (https://github.com/ai-haskell-compiler/aihc)
# into build/aihc. aihc also writes aihc.lock, its dependency plan, here.
AIHC ?= aihc

build-aihc:
	$(AIHC) build . -O2 --build-root build/aihc-target -o build/aihc

# Run spec and lite-spec built by aihc, and check that aihc rejects the
# test/fail cases. spec runs GHC too, hence build.
test-aihc: build
	python3 -I scripts/test_aihc.py "$(AIHC)"

test: build
	cabal test all --test-show-details=direct

demo:
	cabal run hs2max-demo

# MicroHs, vendored at the commit in vendor/MicroHs.ref; update it with
# scripts/vendor.sh. make builds mhs on first use. -C caches modules.
MICROHS := $(CURDIR)/vendor/MicroHs
MHS := $(MICROHS)/bin/mhs
RUNMHS := MHSDIR="$(MICROHS)" "$(MHS)"
DIST := $(CURDIR)/build/dist

# MicroHs's own bin/mhs rule ignores generated/mhs.c, so a regenerated
# file (scripts/vendor.sh) would leave a stale mhs.
$(MHS): $(MICROHS)/generated/mhs.c
	rm -f "$(MHS)"
	$(MAKE) -C "$(MICROHS)"

# Run the lite tests under MicroHs; the scope escape must not compile.
test-mhs: $(MHS)
	$(RUNMHS) -C -ilite/src -ilite/test lite/test/Main.hs -r
	$(RUNMHS) -ilite/src lite/test/fail/ScopeEscape.hs -obuild/scope-escape 2>&1 | grep -q 'type mismatch'

# Write build/out/lite-synth.maxpat with MicroHs.
demo-lite: $(MHS)
	mkdir -p build/out
	$(RUNMHS) -C -ilite/src lite/app/Demo.hs -r

# Build each examples/lite patch into build/out/examples-lite with the
# hs2max-lite binary: build/dist/hs2max-lite by default, or a release binary
# with LITE=path/to/hs2max-lite.
LITE ?= $(DIST)/hs2max-lite

examples-lite: $(LITE)
	mkdir -p build/out/examples-lite
	for f in examples/lite/*.hs; do \
	  (cd build/out/examples-lite && "$(abspath $(LITE))" "$(CURDIR)/$$f") || exit 1; \
	done

# An installed mhs and mcabal in build/mcabal, not ~/.mcabal. mcabal needs
# ghc-compat for every package; it is vendored too.
MCABAL := $(CURDIR)/build/mcabal
MCENV := CABALDIR="$(MCABAL)" PATH="$(MCABAL)/bin:$$PATH"

$(MCABAL)/bin/mcabal: $(MHS)
	$(MAKE) -C "$(MICROHS)" install MCABAL="$(MCABAL)"
	cd vendor/ghc-compat && $(MCENV) mcabal -q install

# Browser playground in build/web: the MicroHs compiler with hs2max-lite
# embedded, as wasm. Needs emscripten.
WEB := $(CURDIR)/build/web

web: $(MCABAL)/bin/mcabal
	cd lite && $(MCENV) mcabal install
	mkdir -p "$(WEB)"
	cd "$(MICROHS)" && $(MCENV) mhs -z -i -imhs -isrc MicroHs.Main --embed-packages base:ghc-compat:hs2max-lite -o"$(WEB)/mhs-hs2max.c"
	# -include: the generated FFI code calls waitpid without <sys/wait.h>
	cd "$(MICROHS)" && emcc -O3 -include sys/wait.h -Isrc/runtime -Isrc/runtime/unix src/runtime/main.c src/runtime/eval.c "$(WEB)/mhs-hs2max.c" -lm \
	  -sMODULARIZE -sEXPORT_NAME=createMhs "-sEXPORTED_RUNTIME_METHODS=['FS','callMain']" -sINVOKE_RUN=0 \
	  -sFORCE_FILESYSTEM=1 -sALLOW_MEMORY_GROWTH -sSTACK_SIZE=5MB -Wno-address-of-packed-member -o "$(WEB)/mhs-hs2max.js"
	rm "$(WEB)/mhs-hs2max.c"
	cp -R lite/web/index.html lite/web/player.js lite/web/vendor "$(WEB)/"

# build/dist/hs2max-lite: the MicroHs compiler with hs2max-lite embedded
# (lite/dist/LiteMain.hs). `hs2max-lite Patch.hs` needs no C compiler. The default heap is
# 50M cells (800 MB, all touched); 10M fits a 1000-box patch 2.5 times over.
# DIST_CFLAGS adds cc flags: -static for a Linux binary that does not depend
# on the glibc version, -arch arm64 -arch x86_64 for a universal macOS one.
# The binary is rebuilt when its sources change, not when DIST_CFLAGS does.
DIST_CFLAGS ?=
DIST_SRC := $(shell find lite/src lite/dist -name '*.hs') $(wildcard $(MICROHS)/src/MicroHs/*.hs) $(MICROHS)/generated/mhs.c

hs2max-lite: $(DIST)/hs2max-lite

# Check build/dist/hs2max-lite runs without other files, and report its size,
# linked libraries and timings on lite/app/Demo.hs.
check-lite: $(DIST)/hs2max-lite
	python3 -I scripts/dist_lite_report.py "$(DIST)/hs2max-lite" lite/app/Demo.hs

$(DIST)/hs2max-lite: $(MCABAL)/bin/mcabal $(DIST_SRC)
	cd lite && $(MCENV) mcabal install
	mkdir -p "$(DIST)"
	cd "$(MICROHS)" && $(MCENV) mhs -z -i -imhs -isrc -i"$(CURDIR)/lite/dist" LiteMain --embed-packages base:ghc-compat:hs2max-lite -o"$(DIST)/hs2max-lite.c"
	# -include: the generated FFI code calls waitpid without <sys/wait.h>
	cd "$(MICROHS)" && $(CC) -O3 -DHEAP_CELLS=10000000 -include sys/wait.h -Isrc/runtime -Isrc/runtime/unix src/runtime/main.c src/runtime/eval.c "$(DIST)/hs2max-lite.c" -lm $(DIST_CFLAGS) -o "$(DIST)/hs2max-lite"
	rm "$(DIST)/hs2max-lite.c"

# Check the playground's patch player against the Max recordings (Node).
test-player:
	node lite/web/check-player.cjs

# Build each example of the playground, and examples/lite, with the browser
# compiler, and play it (Node). Then use the page in a browser.
test-web: test-player
	node lite/web/check.cjs build/web
	$(MAKE) test-page

# Load build/web in headless Chrome, play a patch and use its boxes. Set
# CHROME to the browser when it is not found.
test-page:
	node lite/web/check-page.cjs build/web

serve-web:
	python3 -m http.server -d build/web 8000

# Write build/out/probe.maxpat; opening it in Max writes probe.wav for make test.
probe:
	cabal run hs2max-probe

# Copy the frames the tests read from build/out/probe.wav to test/data.
probe-fixture:
	python3 -I scripts/trim_probe.py build/out/probe.wav test/data/probe.wav 16 1024

# Write test/data/probe-vectors.json from test/data/probe.wav: the recording
# as test data for other implementations (docs/dev/probe-vectors.md).
probe-vectors:
	cabal run -v0 hs2max-probe -- vectors test/data/probe.wav test/data/probe-vectors.json

# Write build/out/player-probe.maxpat; opening it in Max writes
# player-probe.wav, which records objects of the playground's player.
player-probe:
	cabal run hs2max-probe -- player

# Copy the recording's compared frames, and the patch that made it, to
# test/data for make test-player. The patch's WAV path is made relative.
player-probe-fixture:
	python3 -I scripts/trim_probe.py build/out/player-probe.wav test/data/player-probe.wav 16 640
	sed 's|$(CURDIR)/build/out/||g' build/out/player-probe.maxpat > test/data/player-probe.maxpat

# Regenerate src/Hs2Max/Objects.hs and test/data/oracle.json from py2max.
gen:
	uv run --project "$(PY2MAX)" python scripts/gen_objects.py
