.PHONY: build test demo probe probe-fixture gen

# py2max checkout: generates bindings, and runs layout/validation in tests.
PY2MAX ?= $(HOME)/projects/personal/py2max
export MAXGEN_PY2MAX ?= uv run --project "$(PY2MAX)" py2max

build:
	cabal build all

test: build
	cabal test --test-show-details=direct

demo:
	cabal run maxgen-demo

# Write build/out/probe.maxpat; opening it in Max writes probe.wav for make test.
probe:
	cabal run maxgen-probe

# Copy the frames the tests read from build/out/probe.wav to test/data.
probe-fixture:
	python3 -I scripts/trim_probe.py build/out/probe.wav test/data/probe.wav 16 1024

# Regenerate src/MaxGen/Objects.hs and test/data/oracle.json from py2max.
gen:
	uv run --project "$(PY2MAX)" python scripts/gen_objects.py
