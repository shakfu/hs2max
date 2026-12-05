.PHONY: build test demo probe gen

# py2max checkout: generates bindings, and runs layout/validation in tests.
PY2MAX ?= $(HOME)/projects/personal/py2max
export MAXGEN_PY2MAX ?= uv run --project $(PY2MAX) py2max

build:
	cabal build all

test: build
	cabal test --test-show-details=direct

demo:
	cabal run maxgen-demo

# Write build/out/probe.maxpat; opening it in Max writes probe.wav for make test.
probe:
	cabal run maxgen-probe

# Regenerate src/MaxGen/Objects.hs and test/data/oracle.json from py2max.
gen:
	uv run --project $(PY2MAX) python scripts/gen_objects.py
