"""Generate typed Haskell bindings and a test oracle from py2max's port model.

Usage (from the hs2max root):
    uv run --project $PY2MAX python scripts/gen_objects.py

Writes src/Hs2Max/Objects.hs, lite/src/Hs2Max/Lite/Objects.hs and
test/data/oracle.json.
"""

import json
import keyword
import re
from pathlib import Path

import py2max
from py2max.maxref import parser
from py2max.maxref import porttypes as pt
from py2max.maxref.aliases import ALIASES

# Emit kinds an outlet can carry; LIST has no py2max emitter but hs2max's pack does.
KINDS = [("signal", "Signal"), ("bang", "Bang"), ("int", "MInt"), ("float", "MFloat"), ("list", "MList")]
EMIT = {pt.SIGNAL: "Signal", pt.BANG: "Bang", pt.INT: "MInt", pt.FLOAT: "MFloat", pt.LIST: "MList", pt.ANY: "MAny"}

# Hand-written in Hs2Max.Typed / Hs2Max.Variadic, or ports that follow
# arguments or content. pt.has_fixed_ports covers the rest of those.
SKIP = (
    {"inlet", "outlet", "p", "patcher", "bpatcher", "message", "comment", "poly~"}
    # port counts follow arguments, but py2max models them as fixed
    | {"buddy", "bondo", "bucket", "cycle", "mtr", "gate~", "tapout~", "fffb~", "play~", "sfrecord~", "vst~"}
)

HS_KEYWORDS = {
    "case", "class", "data", "default", "deriving", "do", "else", "foreign", "if", "import",
    "in", "infix", "infixl", "infixr", "instance", "let", "module", "newtype", "of", "then",
    "type", "where", "forall", "mdo", "rec", "proc", "pattern", "family", "role", "qualified", "as", "hiding",
}

# Probe sources for the oracle: one py2max object per emit kind.
PROBES = {"Signal": ("cycle~", 0), "Bang": ("metro", 0), "MInt": ("counter", 0), "MFloat": ("flonum", 0)}


def max_text(key: str) -> str:
    """The name Max accepts: a symbolic alias (``*~``) where maxref files it by word."""
    symbolic = [a for a, c in ALIASES.items() if c == key and not any(ch.isalpha() for ch in a)]
    return min(symbolic, key=len) if symbolic else key


def ident(key: str) -> str:
    s = re.sub(r"[^A-Za-z0-9_']", "_", key.replace("~", "_"))
    if not s[0].islower():
        s = "o_" + s
    if s in HS_KEYWORDS or keyword.iskeyword(s):
        s += "'"
    return s


def rejects(name: str, inlet: int) -> list:
    accepts, auth = pt.inlet_acceptance(name, inlet)
    out = []
    for emit, hs in KINDS:
        bad = emit == pt.BANG and pt.inlet_rejects_bang(name, inlet)
        if bad or pt.message_compatible(emit, accepts, auth) is False:
            out.append(hs)
    return out


def describe(key: str):
    name = max_text(key)
    if name in SKIP or key in SKIP or not (pt.has_fixed_ports(name) and pt.has_fixed_ports(key)):
        return None
    n_in, n_out = pt.port_counts(name, name)
    if n_in is None or n_out is None:
        return None
    d = parser.MAXCLASS_DEFAULTS.get(key) or {}
    maxclass = d.get("maxclass")
    rect = d.get("patching_rect")
    otype = list(d.get("outlettype", []))[:n_out]
    otype += [""] * (n_out - len(otype))
    info = parser.get_object_info(key) or {}
    return {
        "key": key,
        "name": name,
        "ident": ident(key),
        "ui": maxclass is not None and maxclass != "newobj",
        "size": [float(rect[2]), float(rect[3])] if rect is not None else [60.0, 22.0],
        "ins": [rejects(name, i) for i in range(n_in)],
        "outs": [EMIT[pt.outlet_emits(name, i)] for i in range(n_out)],
        "outlettype": otype,
        "digest": " ".join(str(info.get("digest", "")).split()),
    }


def hs_list(xs) -> str:
    # spaced: '[' would lex as a Char literal
    return "'[ " + ", ".join(xs) + "]"


def hs_ins(ins) -> str:
    return hs_list(hs_list("'" + k for k in r) for r in ins)


def hs_str(s: str) -> str:
    return json.dumps(s)  # a JSON string literal is a valid Haskell one for ASCII


def render(o) -> str:
    ty = f"Node s {hs_str(o['name'])} {hs_ins(o['ins'])} {hs_list(chr(39) + k for k in o['outs'])}"
    otype = "[" + ", ".join(hs_str(t) for t in o["outlettype"]) + "]"
    digest = o["digest"].replace("-}", "- }")
    doc = f"-- | @{o['name']}@" + (f": {digest}" if digest else "")
    if o["ui"]:
        w, h = o["size"]
        return (
            f"{doc}\n{o['ident']} :: [Pair] -> Patch s ({ty})\n"
            f"{o['ident']} = T.ui ({w}, {h}) {otype}\n"
        )
    return (
        f"{doc}\n{o['ident']} :: [Atom] -> Patch s ({ty})\n"
        f"{o['ident']} = T.obj {otype}\n"
    )


def render_lite(o) -> str:
    ins = "[" + ", ".join("[" + ", ".join(r) + "]" for r in o["ins"]) + "]"
    ports = f"{ins} [{', '.join(o['outs'])}] [{', '.join(hs_str(t) for t in o['outlettype'])}]"
    name = hs_str(o["name"])
    doc = f"-- | @{o['name']}@" + (f": {o['digest'].replace('-}', '- }')}" if o["digest"] else "")
    if o["ui"]:
        w, h = o["size"]
        return f"{doc}\n{o['ident']} :: [Attr] -> Patch s (Node s)\n{o['ident']} = L.ui {name} ({w}, {h}) {ports}\n"
    return f"{doc}\n{o['ident']} :: [Atom] -> Patch s (Node s)\n{o['ident']} = L.obj {name} {ports}\n"


def write_lite(objs) -> None:
    exports = "\n".join(f"  , {o['ident']}" for o in objs)
    table = "\n".join(f"  , L.specOf {o['ident']}" for o in objs[1:])
    head = f"""-- | Constructors for {len(objs)} Max objects, with their port model as values.
--
-- GENERATED by scripts/gen_objects.py from py2max {py2max.__version__}; do not edit.
-- An inlet lists the message kinds py2max knows it rejects.
-- Import qualified: names such as @print@ clash with the Prelude.
module Hs2Max.Lite.Objects
  ( specs
{exports}
  ) where

import Hs2Max.Lite.Core (Atom, Attr, Msg (..), Node, Patch, Spec)
import qualified Hs2Max.Lite.Core as L
import Prelude ()

-- | The port model of every constructor.
specs :: [Spec]
specs =
  [ L.specOf {objs[0]['ident']}
{table}
  ]

"""
    Path("lite/src/Hs2Max/Lite/Objects.hs").write_text(head + "\n".join(render_lite(o) for o in objs))


def main() -> None:
    objs = [o for k in sorted(parser.MAXCLASS_DEFAULTS.keys()) if (o := describe(k))]
    objs = [o for o in objs if o["name"].isascii() and o["digest"].isascii()]
    seen = {}
    for o in objs:
        if o["ident"] in seen:
            raise SystemExit(f"identifier clash: {o['key']} and {seen[o['ident']]} -> {o['ident']}")
        seen[o["ident"]] = o["key"]

    exports = "\n".join(f"  , {o['ident']}" for o in objs)
    table = "\n".join(f"  , T.entry {o['ident']}" for o in objs)
    head = f"""{{-# LANGUAGE DataKinds #-}}

-- | Typed constructors for {len(objs)} Max objects.
--
-- GENERATED by scripts/gen_objects.py from py2max {py2max.__version__}; do not edit.
-- An inlet's type lists the message kinds py2max knows it rejects.
-- Import qualified: names such as @print@ clash with the Prelude.
module Hs2Max.Objects
  ( signatures
{exports}
  ) where

import Data.Aeson.Types (Pair)
import Hs2Max.Typed (Atom, Msg (..), Node, Patch, Signature)
import Hs2Max.Typed qualified as T
import Prelude ()

-- | Name, inlet rejections and outlet kinds of every constructor, read back
-- from the constructors' types.
signatures :: [Signature]
signatures =
  [ {"T.entry " + objs[0]["ident"]}
{chr(10).join(table.splitlines()[1:])}
  ]

"""
    body = "\n".join(render(o) for o in objs)
    Path("src/Hs2Max/Objects.hs").write_text(head + body)
    write_lite(objs)

    oracle = {}
    for o in objs:
        ins = []
        for i in range(len(o["ins"])):
            ins.append(sorted(k for k, (src, so) in PROBES.items() if parser.message_error(src, so, o["name"], i)))
        oracle[o["name"]] = {"ins": ins, "outs": o["outs"]}
    Path("test/data/oracle.json").write_text(json.dumps(oracle, indent=0, sort_keys=True))
    print(f"generated {len(objs)} objects from py2max {py2max.__version__}")


if __name__ == "__main__":
    main()
