// Plays a .maxpat: the Max objects in OBJECTS, and gen.codebox~ code.
//
// index.html loads this file as an AudioWorklet module; check-player.cjs
// loads it in Node. new Engine(doc, samplerate).process(left, right, n)
// renders n samples.
//
// What Max does where it is easy to get wrong:
// - An outlet's cords fire right to left, then bottom to top, by box position.
// - An inlet with a signal cord ignores numbers; without one, the last number
//   is a constant signal.
// - Subpatcher ports are numbered by x.
// - The signal operators hs2max compiles to follow test/data/probe-vectors.json,
//   recorded in Max, and more objects follow player-probe.wav. The other objects follow their reference pages, and
//   caveats() names those a patch uses.
//
// One difference: a block is split where a control event falls, so metro and
// line~ are sample accurate. Max starts them at a signal vector.
'use strict';
{
const VEC = 64; // the longest run of samples between two control checks
const MAX_DEPTH = 400; // nested messages before "stack overflow"
const MAX_EVENTS = 20000; // scheduled events in one process() call
const TAU = 2 * Math.PI;
// The objects and gen operators that match recordings in test/data; check-player.cjs keeps these equal to them.
const MEASURED = new Set(['!-', '!-~', '!/', '!/~', '!=', '!=~', '%', '%~', '&&', '*', '*~', '+', '+~', '-', '-~', '/', '/~', '<', '<=', '<=~', '<~', '==', '==~', '>', '>=', '>=~', '>~', 'abs', 'abs~', 'atodb', 'atodb~', 'biquad~', 'clip', 'clip~', 'cosx~', 'cos~', 'cycle~', 'dbtoa', 'dbtoa~', 'delay~', 'delta~', 'ftom', 'ftom~', 'gate~', 'gen.codebox~', 'log~', 'lores~', 'maximum', 'maximum~', 'minimum', 'minimum~', 'mstosamps~', 'mtof', 'mtof~', 'noise~', 'onepole~', 'phasor~', 'pow', 'pow~', 'rampsmooth~', 'sah~', 'scale', 'selector~', 'sig~', 'sinx~', 'slide~', 'sqrt', 'sqrt~', 'tanh~', 'tanx~', 'tapin~', 'tapout~', 'trunc~', '||']);
// Measured, but only close: see the comment at saw~.
const APPROXIMATE = new Set(['saw~', 'rect~', 'tri~']);
const MEASURED_GEN = new Set(['Param', 'abs', 'acos', 'add', 'and', 'asin', 'atan', 'atan2', 'atodb', 'bool', 'ceil', 'clamp', 'clip', 'cos', 'cosh', 'cycle', 'dbtoa', 'delta', 'div', 'eq', 'exp', 'exp2', 'floor', 'fold', 'fract', 'ftom', 'gt', 'gte', 'if', 'ln', 'log', 'log10', 'log2', 'lt', 'lte', 'max', 'min', 'mix', 'mod', 'mtof', 'mul', 'neg', 'neq', 'noise', 'not', 'or', 'phasor', 'pow', 'sign', 'sin', 'sinh', 'sqrt', 'sub', 'switch', 'tan', 'tanh', 'trunc', 'wrap']);

// ---- small numeric helpers, shared by MSP objects and gen

const mtof = m => 440 * 2 ** ((m - 69) / 12);
const ftom = f => f > 0 ? 69 + 12 * Math.log2(f / 440) : -999;
const dbtoa = d => 10 ** (d / 20);
const atodb = a => a > 0 ? 20 * Math.log10(a) : -999;
const div = (a, b) => b === 0 ? 0 : a / b;
const mod = (a, b) => b === 0 ? 0 : a % b;
const clip = (x, lo, hi) => Math.min(hi, Math.max(lo, x)); // hi when lo > hi, as in Max
const frac = p => { const q = p - Math.floor(p); return Number.isFinite(q) ? q : 0; };
const wrap = (x, lo, hi) => { const [a, b] = lo < hi ? [lo, hi] : [hi, lo]; return a === b ? a : a + frac((x - a) / (b - a)) * (b - a); };
const fold = (x, lo, hi) => { const [a, b] = lo < hi ? [lo, hi] : [hi, lo]; if (a === b) return a; const p = 2 * frac((x - a) / (2 * (b - a))); return a + (p > 1 ? 2 - p : p) * (b - a); };

// ---- gen: GenExpr to a JavaScript function of one block

const GEN_PURE = {
  abs: [1, Math.abs], sqrt: [1, Math.sqrt], tanh: [1, Math.tanh], sinh: [1, Math.sinh], cosh: [1, Math.cosh],
  sin: [1, Math.sin], cos: [1, Math.cos], tan: [1, Math.tan], asin: [1, Math.asin], acos: [1, Math.acos], atan: [1, Math.atan], atan2: [2, Math.atan2],
  exp: [1, Math.exp], exp2: [1, x => 2 ** x], ln: [1, Math.log], log: [1, Math.log], log2: [1, Math.log2], log10: [1, Math.log10], pow: [2, (a, b) => { const y = a ** b; return Number.isFinite(y) ? y : 0; }],
  floor: [1, Math.floor], ceil: [1, Math.ceil], trunc: [1, Math.trunc], fract: [1, x => x - Math.trunc(x)], sign: [1, Math.sign],
  mtof: [1, mtof], ftom: [1, f => 69 + 12 * Math.log2(f / 440)], dbtoa: [1, dbtoa], atodb: [1, atodb],
  min: [2, Math.min], max: [2, Math.max], clip: [3, clip], clamp: [3, clip], wrap: [3, wrap], fold: [3, fold],
  add: [2, (a, b) => a + b], sub: [2, (a, b) => a - b], mul: [2, (a, b) => a * b], div: [2, div], mod: [2, mod], neg: [1, x => -x],
  gt: [2, (a, b) => a > b ? 1 : 0], lt: [2, (a, b) => a < b ? 1 : 0], gte: [2, (a, b) => a >= b ? 1 : 0], lte: [2, (a, b) => a <= b ? 1 : 0],
  eq: [2, (a, b) => a === b ? 1 : 0], neq: [2, (a, b) => a !== b ? 1 : 0],
  not: [1, x => x === 0 ? 1 : 0], bool: [1, x => x !== 0 ? 1 : 0], and: [2, (a, b) => a !== 0 && b !== 0 ? 1 : 0], or: [2, (a, b) => a !== 0 || b !== 0 ? 1 : 0],
  switch: [3, (c, a, b) => c !== 0 ? a : b], mix: [3, (a, b, t) => a + (b - a) * t], noise: [0, () => Math.random() * 2 - 1],
};
// (state, slot, sr, ...args); each call has one state slot
const GEN_STATE = {
  cycle: [1, (S, k, sr, f) => { const y = Math.cos(TAU * S[k]); S[k] = frac(S[k] + f / sr); return y; }],
  phasor: [1, (S, k, sr, f) => S[k] = frac(S[k] + f / sr)], // advances, then outputs
  delta: [1, (S, k, sr, x) => { const y = x - S[k]; S[k] = x; return y; }],
};
const GEN_CONST = { pi: 'Math.PI', twopi: '(2*Math.PI)', halfpi: '(Math.PI/2)', e: 'Math.E', samplerate: 'sr', SAMPLERATE: 'sr', PI: 'Math.PI', TWOPI: '(2*Math.PI)' };
const GEN_BINARY = [
  { '||': 'or' }, { '&&': 'and' }, { '==': 'eq', '!=': 'neq' }, { '<': 'lt', '>': 'gt', '<=': 'lte', '>=': 'gte' },
  { '+': 'add', '-': 'sub' }, { '*': 'mul', '/': 'div', '%': 'mod' },
];

/** A gen Delay. The write position moves once per sample, so reads do not depend on statement order. */
class Delay {
  constructor(size) { this.buf = new Float64Array(size); this.pos = 0; }
  write(x) { this.buf[this.pos] = x; }
  read(d) {
    const n = this.buf.length, k = clip(d, 0, n - 1) || 0, i = Math.floor(k), f = k - i;
    const at = j => this.buf[(this.pos - j + 2 * n) % n];
    return f === 0 ? at(i) : at(i) * (1 - f) + at(Math.min(i + 1, n - 1)) * f;
  }
  step() { if (++this.pos === this.buf.length) this.pos = 0; }
}

function genTokens(code) {
  const re = /\s+|\/\/[^\n]*|\/\*[\s\S]*?\*\/|((?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)|([A-Za-z_]\w*)|(&&|\|\||[=!<>+\-*\/]=|[-+*\/%=<>!?:;,.(){}])/y;
  const out = [];
  let line = 1;
  while (re.lastIndex < code.length) {
    const at = re.lastIndex, m = re.exec(code);
    if (!m) throw new Error(`gen~ line ${line}: unexpected ${JSON.stringify(code[at])}`);
    if (m[1] !== undefined) out.push({ num: Number(m[1]), text: m[1], line });
    else if (m[2] !== undefined) out.push({ id: m[2], text: m[2], line });
    else if (m[3] !== undefined) out.push({ text: m[3], line });
    line += m[0].split('\n').length - 1;
  }
  out.push({ text: 'the end', line });
  return out;
}

/**
 * Compile codebox text. Names are checked and prefixed, so the generated
 * function holds nothing the code can choose except numbers.
 * Supports History, Delay, Param, assignment, if/else and the operators in
 * GEN_PURE and GEN_STATE.
 */
function compileGen(code, sr, nIn, nOut) {
  const toks = genTokens(code), decl = new Map(), vars = new Set(), state = [], delays = [], params = new Map(), ops = new Set();
  let i = 0;
  const peek = t => toks[i].text === t && toks[i].num === undefined;
  const fail = (msg, tok = toks[i]) => { throw new Error(`gen~ line ${tok.line}: ${msg}`); };
  const next = () => toks[i++];
  const eat = t => peek(t) ? next() : fail(`expected ${t}, found ${toks[i].text}`);
  const name = () => toks[i].id === undefined ? fail(`expected a name, found ${toks[i].text}`) : next().id;
  const slot = v => state.push(v) - 1;
  const call = (f, args) => { ops.add(f); return `P.${f}(${args.join(',')})`; };

  function ternary() {
    const c = binary(0);
    if (!peek('?')) return c;
    next(); const a = ternary(); eat(':'); const b = ternary();
    return call('switch', [c, a, b]); // gen runs both branches, so a phasor in either keeps going
  }
  function binary(level) {
    if (level === GEN_BINARY.length) return unary();
    let a = binary(level + 1);
    for (;;) {
      const op = toks[i].num === undefined && Object.hasOwn(GEN_BINARY[level], toks[i].text) && GEN_BINARY[level][toks[i].text];
      if (!op) return a;
      next();
      a = call(op, [a, binary(level + 1)]);
    }
  }
  function unary() {
    if (peek('-')) { next(); ops.add('neg'); return `(-${unary()})`; }
    if (peek('!')) { next(); return call('not', [unary()]); }
    return primary();
  }
  function args() {
    const out = [];
    eat('(');
    if (!peek(')')) do out.push(ternary()); while (peek(',') && next());
    eat(')');
    return out;
  }
  function primary() {
    const t = toks[i];
    if (t.num !== undefined) { next(); return `(${t.num})`; }
    if (peek('(')) { next(); const e = ternary(); eat(')'); return e; }
    const id = name();
    if (peek('.')) {
      const d = decl.get(id);
      next();
      const m = name();
      if (!d || d.kind !== 'Delay' || m !== 'read') fail(`${id}.${m} is not supported`, t);
      const a = args();
      if (a.length !== 1) fail(`${id}.read takes 1 argument`, t);
      return `D[${d.k}].read(${a[0]})`;
    }
    if (peek('(')) {
      const a = args();
      const table = Object.hasOwn(GEN_PURE, id) ? GEN_PURE : Object.hasOwn(GEN_STATE, id) ? GEN_STATE : fail(`the player has no gen operator ${id}`, t);
      if (a.length !== table[id][0]) fail(`${id} takes ${table[id][0]} arguments, got ${a.length}`, t);
      ops.add(id);
      return table === GEN_PURE ? call(id, a) : `Q.${id}(${['S', slot(0), 'sr', ...a].join(',')})`;
    }
    const d = decl.get(id), port = /^in([1-9]\d*)$/.exec(id);
    if (d && d.kind !== 'Delay') return `S[${d.k}]`;
    if (vars.has(id)) return `v_${id}`;
    if (id === 'in') return 'i1[t]';
    if (port) return +port[1] <= nIn ? `i${port[1]}[t]` : '0';
    if (Object.hasOwn(GEN_CONST, id)) return GEN_CONST[id];
    return fail(`${id} is not defined`, t);
  }
  function declaration(kind) {
    do {
      const t = toks[i], id = name();
      if (decl.has(id)) fail(`${id} is declared twice`, t);
      let init = 0;
      if (peek('(')) {
        next();
        const sign = peek('-') ? (next(), -1) : 1;
        if (toks[i].num !== undefined) init = sign * next().num;
        else if (kind === 'Delay' && toks[i].id && toks[i].id.toLowerCase() === 'samplerate') { next(); init = sr; if (peek('*')) { next(); init *= next().num; } }
        else fail(`the player needs a number for ${id}`);
        if (kind === 'Param') while (!peek(')') && i < toks.length - 1) next(); // min, max, default
        eat(')');
      }
      if (kind === 'Delay') {
        const size = Math.ceil(init) || sr;
        if (!(size >= 1 && size <= 2 ** 25)) fail(`Delay ${id} has a bad size`, t);
        decl.set(id, { kind, k: delays.push(size) - 1 });
      } else {
        decl.set(id, { kind, k: slot(init) });
        if (kind === 'Param') params.set(id, decl.get(id).k);
      }
    } while (peek(',') && next());
    eat(';');
    return '';
  }
  function block() {
    if (!peek('{')) return statement();
    next();
    let s = '';
    while (!peek('}')) { if (i === toks.length - 1) fail('expected }'); s += statement(); }
    next();
    return s;
  }
  function statement() {
    if (peek(';')) { next(); return ''; }
    const t = toks[i], id = name();
    if (id === 'Param') ops.add('Param');
    if (id === 'History' || id === 'Delay' || id === 'Param') return declaration(id);
    if (id === 'if') {
      ops.add('if');
      eat('('); const c = ternary(); eat(')');
      const a = block();
      let b = '';
      if (toks[i].id === 'else') { next(); b = block(); }
      return `if(${c}!==0){${a}}else{${b}}\n`;
    }
    const d = decl.get(id);
    if (peek('.')) {
      next();
      const m = name();
      if (!d || d.kind !== 'Delay' || m !== 'write') fail(`${id}.${m} is not supported`, t);
      const a = args();
      if (a.length !== 1) fail(`${id}.write takes 1 argument`, t);
      eat(';');
      return `D[${d.k}].write(${a[0]});\n`;
    }
    const op = ['=', '+=', '-=', '*=', '/='].find(peek) || fail(`the player does not support this statement: ${id} ${toks[i].text}`, t);
    next();
    if (d && d.kind !== 'History') fail(`cannot assign to ${id}`, t);
    if (/^in\d*$/.test(id)) fail(`cannot assign to ${id}`, t);
    let e = ternary();
    eat(';');
    if (op !== '=') {
      if (!d && !vars.has(id)) fail(`${id} is not defined`, t);
      e = call(GEN_BINARY[op === '+=' || op === '-=' ? 4 : 5][op[0]], [d ? `S[${d.k}]` : `v_${id}`, e]);
    }
    if (d) return `S[${d.k}]=${e};\n`;
    vars.add(id);
    return `v_${id}=${e};\n`;
  }

  let body = '';
  while (i < toks.length - 1) body += statement();
  const range = (n, f) => Array.from({ length: n }, (_, k) => f(k + 1)).join('');
  const js = range(nIn, k => `const i${k}=I[${k - 1}];`) + range(nOut, k => `const o${k}=O[${k - 1}];`)
    + 'for(let t=0;t<n;t++){\n' + [...vars].map(v => `let v_${v}=0;`).join('') + '\n' + body
    + range(nOut, k => `o${k}[t]=${vars.has('out' + k) ? 'v_out' + k : k === 1 && vars.has('out') ? 'v_out' : '0'};`)
    + '\nfor(let k=0;k<D.length;k++)D[k].step();}';
  const fn = new Function('I', 'O', 'n', 'S', 'D', 'P', 'Q', 'sr', js);
  const S = Float64Array.from(state), D = delays.map(n => new Delay(n));
  const pick = table => Object.fromEntries(Object.entries(table).map(([k, v]) => [k, v[1]]));
  const P = pick(GEN_PURE), Q = pick(GEN_STATE);
  return { ops, run: (I, O, n) => fn(I, O, n, S, D, P, Q, sr), setParam: (id, v) => params.has(id) && (S[params.get(id)] = v, true) };
}

// ---- box text

/** Split Max text into atoms: \ escapes, " quotes; , and ; stand alone. */
function atoms(text) {
  const out = [];
  let cur = '', open = false, quoted = false, plain = true;
  const push = () => {
    if (open) {
      const isNum = plain && /^[-+]?(\d+\.?\d*|\.\d+)([eE][-+]?\d+)?$/.test(cur);
      out.push({ v: isNum ? Number(cur) : cur, float: isNum && /[.eE]/.test(cur), sep: false });
    }
    cur = ''; open = false; plain = true;
  };
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (c === '\\' && i + 1 < text.length) { cur += text[++i]; open = true; plain = false; }
    else if (c === '"') { quoted = !quoted; open = true; plain = false; }
    else if (quoted) cur += c;
    else if (/\s/.test(c)) push();
    else if (c === ',' || c === ';') { push(); out.push({ v: c, float: false, sep: true }); }
    else { cur += c; open = true; }
  }
  push();
  return out;
}

/** Object text as name, arguments, which are floats, and @attributes. */
function parseObject(text) {
  const [head, ...rest] = atoms(text), args = [], attrs = new Map();
  args.float = [];
  let attr = null;
  for (const a of rest) {
    if (typeof a.v === 'string' && /^@[A-Za-z]/.test(a.v)) attrs.set(a.v.slice(1), attr = []);
    else if (attr) attr.push(a.v);
    else { args.push(a.v); args.float.push(a.float); }
  }
  return { name: head ? String(head.v) : '', args, attrs };
}

const isNum = v => typeof v === 'number';
const numOr = (v, d) => isNum(v) ? v : d;
const show = v => isNum(v) && !Number.isInteger(v) ? String(+v.toFixed(6)) : String(v);
const BANG = ['bang'];
// A time in ms. A note value such as 4n needs a transport, which the player lacks.
const time = (x, v, d) => {
  if (typeof v === 'string' && v !== 'bang') x.note(`${x.name} ${v}: tempo-relative times are not played; using ${d} ms`);
  return numOr(v, d);
};

// ---- objects
//
// OBJECTS[name](x, args) sets up box x:
//   x.msg(inlet, m)  a message: ['bang'], [60], [60, 100], ['set', 3]. Returning
//                    false leaves a number to set the signal inlet's constant.
//   x.in             one starting value per signal inlet
//   x.nsig, x.run(I, O, n)  signal outlets, and n samples of them
// and calls x.out(outlet, m), x.after(ms, f), x.show(value).

const OBJECTS = {};
const def = (names, f) => { for (const n of names.split(' ')) OBJECTS[n] = f; };

// -- user interface

def('toggle', x => {
  let v = 0;
  const set = n => { v = n; x.show(v !== 0 ? 1 : 0); };
  x.isOn = () => v !== 0;
  x.msg = (i, m) => {
    if (m[0] === 'bang') { set(v !== 0 ? 0 : 1); x.out(0, [v]); }
    else if (m[0] === 'set') set(numOr(m[1], 0));
    else if (isNum(m[0])) { set(m[0]); x.out(0, [v]); }
  };
  x.click = () => x.msg(0, BANG);
});
def('button', x => { x.msg = () => { x.flash(); x.out(0, BANG); }; x.click = () => x.msg(0, BANG); });
// Max: a number box holds minimum..maximum. A slider holds 0..size-1 and sends v * mult + min, rounded;
// with floatoutput it holds 0..size and does not round.
const numberBox = (fix, send = v => v) => x => {
  let v = fix(0, x.box);
  const set = n => { v = fix(n, x.box); x.show(v); };
  x.show(v);
  x.msg = (i, m) => {
    if (m[0] === 'set') { if (isNum(m[1])) set(m[1]); return; }
    if (isNum(m[0])) set(m[0]);
    else if (m[0] !== 'bang') return;
    x.out(0, [send(v, x.box)]);
  };
  x.click = n => { if (isNum(n)) x.msg(0, [n]); };
};
const bounded = (v, b) => clip(v, numOr(b.minimum, -Infinity), numOr(b.maximum, Infinity));
def('number', numberBox((v, b) => Math.trunc(bounded(v, b))));
def('flonum', numberBox(bounded));
def('slider dial', numberBox(
  (v, b) => b.floatoutput ? clip(v, 0, numOr(b.size, 128)) : clip(Math.trunc(v), 0, Math.max(0, numOr(b.size, 128) - 1)),
  (v, b) => { const y = v * numOr(b.mult, 1) + numOr(b.min, 0); return b.floatoutput ? y : Math.round(y); }));
def('message', x => {
  let text = x.box.text || '';
  const set = m => { text = m.map(show).join(' '); x.showText(text); };
  const fire = m => {
    x.flash();
    const parts = [[]]; // split at , and ;
    for (const a of atoms(text)) {
      if (a.sep) { parts.push([]); if (a.v === ';') parts.at(-1).to = true; continue; }
      const sub = typeof a.v === 'string' && a.v.replace(/\$([1-9])/g, (_, k) => m[k - 1] === undefined ? '0' : show(m[k - 1]));
      parts.at(-1).push(sub !== false && sub !== a.v ? (sub !== '' && Number.isFinite(+sub) ? +sub : sub) : a.v);
    }
    let to = null;
    for (const p of parts) {
      if (p.to) to = p.shift();
      if (!p.length) continue;
      if (to === null) x.out(0, [...p]); else x.eng.broadcast(to, [...p]);
    }
  };
  x.msg = (i, m) => {
    if (i === 1) set(m);
    else if (m[0] === 'set') set(m.slice(1));
    else if (m[0] === 'append') set([text, ...m.slice(1)]);
    else fire(m[0] === 'bang' ? [] : m);
  };
  x.click = () => fire([]);
});

// -- control

def('loadbang', x => { x.load = () => x.out(0, BANG); x.msg = x.load; });
def('loadmess', (x, a) => {
  if (a.length > 256) x.note(`loadmess: only 256 of ${a.length} items are sent, as in Max; use a message box`);
  x.load = () => x.out(0, a.length ? a.slice(0, 256) : BANG);
  x.msg = x.load;
});
def('metro', (x, a) => {
  let ms = time(x, a[0], 5), ev = null;
  if (x.attrs.has('interval')) { ms = time(x, x.attrs.get('interval')[0], ms); x.attrs.delete('interval'); }
  const tick = () => { ev = x.after(Math.max(1, ms), tick); x.out(0, BANG); };
  const stop = () => { if (ev) ev.dead = true; ev = null; };
  x.msg = (i, m) => {
    if (i === 1) { ms = time(x, m[0], ms); return; }
    if (m[0] === 'bang' || (isNum(m[0]) && m[0] !== 0)) { stop(); tick(); }
    else if (m[0] === 0 || m[0] === 'stop') stop();
  };
  if (x.attrs.has('active')) { const on = x.attrs.get('active')[0]; x.attrs.delete('active'); if (on) x.load = tick; }
});
def('delay del', (x, a) => {
  let ms = time(x, a[0], 0), ev = null;
  const stop = () => { if (ev) ev.dead = true; ev = null; };
  x.msg = (i, m) => {
    if (i === 1) { ms = time(x, m[0], ms); return; }
    if (m[0] === 'stop') return stop();
    if (isNum(m[0])) ms = m[0]; else if (m[0] !== 'bang') return;
    stop();
    ev = x.after(Math.max(0, ms), () => { ev = null; x.out(0, BANG); });
  };
});
def('random', (x, a) => {
  let n = numOr(a[0], 1);
  x.msg = (i, m) => { if (i === 1) n = numOr(m[0], n); else if (m[0] === 'bang') x.out(0, [Math.floor(Math.random() * Math.max(1, n))]); };
});
def('drunk', (x, a) => {
  let max = numOr(a[0], 128), step = numOr(a[1], 2), v = Math.floor(max / 2);
  x.msg = (i, m) => {
    if (i === 1) max = numOr(m[0], max);
    else if (i === 2) step = numOr(m[0], step);
    else if (isNum(m[0])) x.out(0, [v = clip(Math.trunc(m[0]), 0, max - 1)]);
    else if (m[0] === 'bang') { const s = Math.max(1, Math.abs(step)) - 1; x.out(0, [v = clip(v + Math.floor(Math.random() * (2 * s + 1)) - s, 0, max - 1)]); }
  };
});
def('counter', (x, a) => {
  // counter [max] | min max | direction min max; direction 0 up, 1 down, 2 both
  const n = a.filter(isNum);
  let [dir, lo, hi] = n.length >= 3 ? n : n.length === 2 ? [0, n[0], n[1]] : [0, 0, n.length ? n[0] : 2 ** 31 - 1];
  let v = null, sign = dir === 1 ? -1 : 1, carries = 0, wasLo = false, wasHi = false;
  const start = () => sign > 0 ? lo : hi;
  const emit = () => {
    const atHi = v === hi && sign > 0, atLo = v === lo && sign < 0;
    if (atHi) x.out(3, [++carries]);
    if (atHi !== wasHi) x.out(2, [atHi ? 1 : 0]);
    if (atLo !== wasLo) x.out(1, [atLo ? 1 : 0]);
    wasHi = atHi; wasLo = atLo;
    x.out(0, [v]);
  };
  const count = () => {
    if (v === null) v = start();
    else if (v + sign > hi || v + sign < lo) { if (dir === 2) { sign = -sign; v = clip(v + sign, lo, hi); } else v = start(); }
    else v += sign;
    emit();
  };
  x.msg = (i, m) => {
    const k = numOr(m[0], null);
    if (i === 0) { if (k !== null || m[0] === 'bang') count(); }
    else if (i === 1) { if (k !== null) { dir = k; sign = dir === 1 ? -1 : 1; } }
    else if (i === 2) v = k === null ? null : k - sign;
    else if (i === 3) { v = k === null ? start() : k; emit(); }
    else if (k !== null) hi = k;
  };
});
def('trigger t', (x, a) => {
  const kinds = a.length ? [...a] : ['i', 'i'];
  const conv = (k, m) => {
    const v = m[0] === 'bang' ? 0 : m[0];
    switch (k) {
      case 'b': case 'bang': return BANG;
      case 'i': case 'int': return [isNum(v) ? Math.trunc(v) : 0];
      case 'f': case 'float': return [isNum(v) ? v : 0];
      case 's': case 'l': case 'a': case 'symbol': case 'list': case 'anything': return m;
      default: return [k];
    }
  };
  x.msg = (i, m) => { for (let k = kinds.length - 1; k >= 0; k--) x.out(k, conv(kinds[k], m)); };
});
def('select sel', (x, a) => {
  const keys = a.length ? [...a] : [0];
  x.msg = (i, m) => {
    if (i > 0) { keys[i - 1] = m[0]; return; }
    const k = keys.indexOf(m[0]);
    if (k >= 0) x.out(k, BANG); else x.out(keys.length, m);
  };
});
def('route', (x, a) => {
  const keys = [...a];
  x.msg = (i, m) => {
    if (i > 0) { keys[i - 1] = m[0]; return; }
    const k = keys.indexOf(m[0]);
    if (k < 0) x.out(keys.length, m); else x.out(k, m.length > 1 ? m.slice(1) : BANG);
  };
});
def('gate', (x, a) => {
  const n = Math.max(1, numOr(a[0], 1));
  let open = numOr(a[1], 0);
  x.msg = (i, m) => { if (i === 0) { if (isNum(m[0])) open = clip(Math.trunc(m[0]), 0, n); } else if (open > 0) x.out(open - 1, m); };
});
def('switch', (x, a) => {
  let open = numOr(a[1], 0);
  x.msg = (i, m) => { if (i === 0) { if (isNum(m[0])) open = Math.trunc(m[0]); } else if (i === open) x.out(0, m); };
});
const packer = everyInletHot => (x, a) => {
  const kinds = a.length ? [...a] : [0, 0], isFloat = a.float, v = [...kinds];
  const put = (k, u) => { if (k < v.length) v[k] = isNum(kinds[k]) ? (isFloat[k] ? numOr(u, 0) : Math.trunc(numOr(u, 0))) : u; };
  x.msg = (i, m) => {
    if (m[0] !== 'bang') m.forEach((u, k) => put(i + k, u));
    if (i === 0 || everyInletHot) x.out(0, [...v]);
  };
};
def('pack', packer(false));
def('pak', packer(true));
def('unpack', (x, a) => {
  const n = a.length || 2;
  x.msg = (i, m) => {
    if (m[0] === 'bang') return;
    for (let k = Math.min(n, m.length) - 1; k >= 0; k--) x.out(k, [isNum(m[k]) && isNum(a[k]) && !a.float[k] ? Math.trunc(m[k]) : m[k]]);
  };
});
const store = fix => (x, a) => {
  let v = fix(numOr(a[0], 0));
  x.msg = (i, m) => {
    if (m[0] === 'set') { v = fix(numOr(m[1], v)); return; }
    if (isNum(m[0])) v = fix(m[0]); else if (m[0] !== 'bang') return;
    if (i === 0) x.out(0, [v]);
  };
};
def('int i', store(Math.trunc));
def('float f', store(v => v));
// A box with an int argument, or none, computes on ints, as Max does.
// An int divisor of 0 acts as 1.
const binary = (f, dflt = 0) => (x, a) => {
  const fix = a.float[0] ? v => v : Math.trunc;
  let l = 0, r = fix(numOr(a[0], dflt));
  x.msg = (i, m) => {
    if (i === 1) { r = fix(numOr(m[0], r)); return; }
    if (isNum(m[0])) l = fix(m[0]); else if (m[0] !== 'bang') return;
    if (isNum(m[1])) r = fix(m[1]);
    x.out(0, [fix(f(l, dflt === 1 && !a.float[0] && r === 0 ? 1 : r))]);
  };
};
const BINARY = {
  '+': (a, b) => a + b, '-': (a, b) => a - b, '*': (a, b) => a * b, '/': div, '%': mod, '!-': (a, b) => b - a, '!/': (a, b) => div(b, a),
  '==': (a, b) => +(a === b), '!=': (a, b) => +(a !== b), '<': (a, b) => +(a < b), '>': (a, b) => +(a > b), '<=': (a, b) => +(a <= b), '>=': (a, b) => +(a >= b),
  '&&': (a, b) => +(a !== 0 && b !== 0), '||': (a, b) => +(a !== 0 || b !== 0), minimum: Math.min, maximum: Math.max,
};
for (const [n, f] of Object.entries(BINARY)) def(n, binary(f, n === '/' || n === '%' ? 1 : 0));
const unary = f => (x, a) => {
  let last = [0];
  x.msg = (i, m) => { if (m.every(isNum)) last = m; else if (m[0] !== 'bang') return; x.out(0, last.map(v => f(v, a))); };
};
def('abs', unary(Math.abs));
def('sqrt', unary(Math.sqrt));
def('mtof', unary(mtof));
def('ftom', unary((v, a) => a.float[0] ? ftom(v) : Math.round(ftom(v))));
def('dbtoa', unary(dbtoa));
def('atodb', unary(atodb));
def('pow', (x, a) => {
  let l = 0, r = numOr(a[0], 0);
  x.msg = (i, m) => { if (i === 1) { r = numOr(m[0], r); return; } l = numOr(m[0], l); x.out(0, [l ** r]); };
});
def('clip', (x, a) => {
  const v = [0, numOr(a[0], 0), numOr(a[1], 0)];
  x.msg = (i, m) => { if (!m.every(isNum)) return; if (i > 0) v[i] = m[0]; else x.out(0, m.map(u => clip(u, v[1], v[2]))); };
});
// With an exponent above 1, scale's default is classic mode. Its curve is fitted to Max: the formula on the
// reference page gives other values. @classic 0 is a power of the scaled input.
def('scale', (x, a) => {
  const classic = !x.attrs.has('classic') || x.attrs.get('classic')[0] === 1;
  if (classic || x.attrs.get('classic')[0] === 0) x.attrs.delete('classic');
  const p = [0, 127, 0, 1, 1].map((d, k) => numOr(a[k], d)), fix = a.length === 0 || a.float.some(Boolean) ? v => v : Math.trunc;
  let last = 0;
  x.msg = (i, m) => {
    if (i > 0) { p[i - 1] = numOr(m[0], p[i - 1]); return; }
    last = numOr(m[0], last);
    let u = div(last - p[0], p[1] - p[0]);
    if (!classic) u = Math.sign(u) * Math.abs(u) ** p[4];
    else if (p[4] > 1) u = last === 0 && p[0] === 0 ? 0 : p[4] ** (Math.sign(p[1] - p[0]) * (last + Math.abs(p[0]) - Math.abs(p[1] - p[0])));
    x.out(0, [fix(p[2] + (p[3] - p[2]) * u)]);
  };
});
def('change', (x, a) => {
  let v = numOr(a[0], 0);
  x.msg = (i, m) => {
    if (m[0] === 'set') { v = numOr(m[1], v); return; }
    if (!isNum(m[0]) || m[0] === v) return;
    const old = v;
    v = m[0];
    if (old !== 0 && v === 0) x.out(2, [1]);
    if (old === 0 && v !== 0) x.out(1, [1]);
    x.out(0, [v]);
  };
});
def('split', (x, a) => {
  const v = [0, numOr(a[0], 0), numOr(a[1], 0)];
  x.msg = (i, m) => { if (!isNum(m[0])) return; if (i > 0) v[i] = m[0]; else x.out(m[0] >= v[1] && m[0] <= v[2] ? 0 : 1, m); };
});
def('togedge', x => {
  let v = 0;
  x.msg = (i, m) => { const n = m[0] === 'bang' ? +(v === 0) : numOr(m[0], v), was = v; v = n; if (was === 0 && n !== 0) x.out(0, BANG); if (was !== 0 && n === 0) x.out(1, BANG); };
});
def('prepend', (x, a) => { let p = [...a]; x.msg = (i, m) => { if (m[0] === 'set') p = m.slice(1); else x.out(0, [...p, ...m]); }; });
def('append', (x, a) => { let p = [...a]; x.msg = (i, m) => { if (m[0] === 'set') p = m.slice(1); else x.out(0, [...m, ...p]); }; });
def('zl.lookup', (x, a) => { // a 0-based index, or a list of them, into the list at the right inlet
  const max = numOr((x.attrs.get('zlmaxsize') || [])[0], 256);
  let table = [], last = [];
  const hold = m => {
    table = m.slice(0, max);
    if (m.length > max) x.note(`zl.lookup: only ${max} of ${m.length} items fit; set @zlmaxsize`);
  };
  x.attrs.delete('zlmaxsize');
  hold(a);
  x.msg = (i, m) => {
    if (i === 1) { hold(m); return; }
    if (m[0] !== 'bang') last = m;
    const found = last.map(k => table[k]).filter(v => v !== undefined);
    if (found.length) x.out(0, found);
  };
});
def('line', (x, a) => {
  const fix = a.float[0] ? v => v : Math.trunc;
  let v = numOr(a[0], 0), grain = numOr(a[1], 20), ms = 0, ev = null;
  x.msg = (i, m) => {
    if (i === 1) { ms = numOr(m[0], ms); return; }
    if (i === 2) { grain = numOr(m[0], grain); return; }
    if (ev) ev.dead = true;
    ev = null;
    if (!isNum(m[0])) return; // stop
    const from = v, to = m[0], dur = Math.max(0, numOr(m[1], ms)), g = Math.max(1, grain);
    let t = 0;
    ms = 0; // a ramp time holds for one target
    const step = () => {
      const last = t >= dur;
      v = last ? to : from + (to - from) * t / dur;
      if (!last) { const d = Math.min(g, dur - t); t += d; ev = x.after(d, step); }
      x.out(0, [fix(v)]);
      if (last) x.out(1, BANG);
    };
    step();
  };
});
def('makenote', (x, a) => {
  let vel = numOr(a[0], 0), dur = time(x, a[1], 0);
  x.msg = (i, m) => {
    if (i === 1) { vel = numOr(m[0], vel); return; }
    if (i === 2) { dur = time(x, m[0], dur); return; }
    if (!isNum(m[0])) return;
    const p = m[0];
    vel = numOr(m[1], vel); dur = time(x, m[2], dur);
    x.after(Math.max(0, dur), () => { x.out(1, [0]); x.out(0, [p]); });
    x.out(1, [vel]); x.out(0, [p]);
  };
});
def('print', (x, a) => { const tag = a.length ? a.map(show).join(' ') : 'print'; x.msg = (i, m) => x.eng.print(`${tag}: ${m.map(show).join(' ')}`); });
def('send s', (x, a) => { x.msg = (i, m) => x.eng.broadcast(a[0], m); });
def('receive r', (x, a) => { x.receives = a[0]; x.msg = (i, m) => x.out(0, m); });

// -- signal: arithmetic

const map2 = f => (x, a) => { x.in = [0, numOr(a[0], 0)]; x.run = ([p, q], [o], n) => { for (let t = 0; t < n; t++) o[t] = f(p[t], q[t]); }; };
const map1 = f => x => { x.in = [0]; x.run = ([p], [o], n) => { for (let t = 0; t < n; t++) o[t] = f(p[t]); }; };
const MAP2 = {
  '+~': (a, b) => a + b, '-~': (a, b) => a - b, '*~': (a, b) => a * b, '/~': div, '%~': mod, '!-~': (a, b) => b - a, '!/~': (a, b) => div(b, a),
  '>~': (a, b) => +(a > b), '<~': (a, b) => +(a < b), '==~': (a, b) => +(a === b), '!=~': (a, b) => +(a !== b), '>=~': (a, b) => +(a >= b), '<=~': (a, b) => +(a <= b),
  'minimum~': Math.min, 'maximum~': Math.max,
};
const MAP1 = {
  'abs~': Math.abs, 'sqrt~': v => v < 0 ? 0 : Math.sqrt(v), 'tanh~': Math.tanh, 'mtof~': mtof, 'ftom~': f => f > 0 ? ftom(f) : 0, 'dbtoa~': dbtoa, 'atodb~': atodb,
  'cos~': v => Math.cos(TAU * v), 'sinx~': Math.sin, 'cosx~': Math.cos, 'tanx~': Math.tan, 'trunc~': Math.trunc,
};
for (const [n, f] of Object.entries(MAP2)) def(n, map2(f));
for (const [n, f] of Object.entries(MAP1)) def(n, map1(f));
// the exponent is at the left inlet, the base at the right
def('pow~', (x, a) => { x.in = [0, numOr(a[0], 0)]; x.run = ([e, b], [o], n) => { for (let t = 0; t < n; t++) { const y = b[t] ** e[t]; o[t] = Number.isFinite(y) ? y : 0; } }; });
// base 0 is e; an input of 0 or less gives 1e-8, as its reference page says
def('log~', (x, a) => { x.in = [0, numOr(a[0], 0)]; x.run = ([p, b], [o], n) => { for (let t = 0; t < n; t++) o[t] = p[t] <= 0 ? 1e-8 : b[t] === 1 ? 0 : b[t] > 0 ? Math.log(p[t]) / Math.log(b[t]) : Math.log(p[t]); }; });
def('mstosamps~', x => { x.in = [0]; x.run = ([p], [o], n) => { for (let t = 0; t < n; t++) o[t] = p[t] * x.sr / 1000; }; });
def('sig~', (x, a) => { x.in = [numOr(a[0], 0)]; x.run = ([p], [o], n) => { for (let t = 0; t < n; t++) o[t] = p[t]; }; });
def('clip~', (x, a) => { x.in = [0, numOr(a[0], 0), numOr(a[1], 0)]; x.run = ([p, lo, hi], [o], n) => { for (let t = 0; t < n; t++) o[t] = clip(p[t], lo[t], hi[t]); }; });
def('selector~', (x, a) => {
  const k = Math.max(1, numOr(a[0], 1));
  x.in = [numOr(a[1], 0), ...Array(k).fill(0)];
  x.run = (I, [o], n) => { for (let t = 0; t < n; t++) { const c = Math.trunc(I[0][t]); o[t] = c >= 1 ? I[Math.min(c, k)][t] : 0; } };
});
def('gate~', (x, a) => {
  const k = Math.max(1, numOr(a[0], 1));
  x.in = [numOr(a[1], 0), 0];
  x.nsig = k;
  x.run = ([c, p], O, n) => { for (let j = 0; j < k; j++) for (let t = 0; t < n; t++) O[j][t] = clip(Math.trunc(c[t]), 0, k) === j + 1 ? p[t] : 0; };
});

// -- signal: sources

def('cycle~', (x, a) => {
  let p = 0;
  x.in = [numOr(a[0], 0), 0];
  x.run = ([f, ph], [o], n) => { for (let t = 0; t < n; t++) { o[t] = Math.cos(TAU * (p + ph[t])); p = frac(p + f[t] / x.sr); } };
});
def('phasor~', (x, a) => {
  let p = 0;
  x.in = [numOr(a[0], 0)];
  x.msg = (i, m) => i === 1 && isNum(m[0]) ? void (p = frac(m[0])) : false;
  // subtracts 1 once when the phase passes 1, as measured: it can output 1
  x.run = ([f], [o], n) => { for (let t = 0; t < n; t++) { o[t] = p; const q = p + f[t] / x.sr; p = !Number.isFinite(q) ? 0 : q > 1 ? q - 1 : q < 0 ? q - Math.floor(q) : q; } };
});
// saw~, rect~ and tri~ swing between -0.5 and 0.5, and advance the phase before they output. Max rounds their
// corners with a longer curve, and takes about 0.1 s to settle around 0; the player does neither.
// blep rounds a step at phase 0 over one sample each side.
const blep = (p, dt) => { if (dt <= 0) return 0; if (p < dt) { const u = p / dt; return u + u - u * u - 1; } if (p > 1 - dt) { const u = (p - 1) / dt; return u * u + u + u + 1; } return 0; };
const shape = (duty, f) => (x, a) => {
  let p = 0;
  x.in = duty === null ? [numOr(a[0], 0)] : [numOr(a[0], 0), numOr(a[1], duty)];
  x.run = ([fr, d], [o], n) => { for (let t = 0; t < n; t++) { const dt = Math.min(0.5, Math.abs(fr[t] / x.sr)); p = frac(p + fr[t] / x.sr); o[t] = f(p, dt, d ? clip(d[t], 0.001, 0.999) : 0); } };
};
def('saw~', shape(null, (p, dt) => { const q = frac(p + 0.5); return q - 0.5 - blep(q, dt) / 2; }));
def('rect~', shape(0.5, (p, dt, d) => (p < d ? -0.5 : 0.5) - (blep(p, dt) - blep(frac(p - d), dt)) / 2));
def('tri~', shape(0.5, (p, dt, d) => (p < d ? p / d : (1 - p) / (1 - d)) - 0.5));
def('noise~', x => { x.run = (I, [o], n) => { for (let t = 0; t < n; t++) o[t] = Math.random() * 2 - 1; }; });
def('pink~', x => { // Paul Kellet's filter
  let a = 0, b = 0, c = 0;
  x.run = (I, [o], n) => { for (let t = 0; t < n; t++) { const w = Math.random() * 2 - 1; a = 0.99765 * a + w * 0.0990460; b = 0.96300 * b + w * 0.2965164; c = 0.57000 * c + w * 1.0526913; o[t] = (a + b + c + w * 0.1848) * 0.2; } };
});
def('click~', x => {
  let due = false;
  x.msg = (i, m) => { if (m[0] === 'bang') due = true; };
  x.run = (I, [o], n) => { o.fill(0, 0, n); if (due) o[0] = 1; due = false; };
});
def('line~', (x, a) => {
  let v = numOr(a[0], 0), queue = [], left = 0, step = 0, ms = 0, ringing = false;
  const next = () => { const [to, dur] = queue.shift(); left = Math.max(1, Math.round(dur * x.sr / 1000)); step = { to, inc: (to - v) / left }; };
  x.msg = (i, m) => {
    if (i === 1) { ms = numOr(m[0], ms); return; }
    if (!isNum(m[0])) { if (m[0] === 'stop') { queue = []; left = 0; ringing = false; } return; }
    const nums = m.filter(isNum);
    queue = []; left = 0; ringing = true;
    if (nums.length === 1 && ms <= 0) { v = nums[0]; ringing = false; return; }
    for (let k = 0; k < nums.length; k += 2) queue.push([nums[k], Math.max(0, nums.length === 1 ? ms : numOr(nums[k + 1], 0))]);
    ms = 0;
  };
  x.run = (I, [o], n) => {
    for (let t = 0; t < n; t++) {
      while (left === 0 && queue.length) { if (queue[0][1] > 0) next(); else v = queue.shift()[0]; }
      if (left > 0) { v = --left === 0 ? step.to : v + step.inc; }
      o[t] = v;
    }
    if (ringing && left === 0 && !queue.length) { ringing = false; x.after(0, () => x.out(1, BANG)); }
  };
});

// -- signal: memory

def('delay~', (x, a) => {
  const max = Math.max(1, Math.trunc(numOr(a[0], 512))), buf = new Float64Array(Math.min(max, 2 ** 25) + 1), len = buf.length;
  let w = 0;
  x.in = [0, numOr(a[1], 0)];
  x.run = ([p, d], [o], n) => { for (let t = 0; t < n; t++) { buf[w] = p[t]; o[t] = buf[(w - (clip(Math.trunc(d[t]), 0, len - 1) || 0) + len) % len]; if (++w === len) w = 0; } };
});
def('tapin~', (x, a) => {
  const tap = x.tap = { buf: new Float64Array(Math.ceil(clip(numOr(a[0], 100), 1, 600000) * x.sr / 1000) + VEC + 2), w: 0 };
  x.in = [0];
  x.nsig = 0;
  x.run = ([p], O, n) => { for (let t = 0; t < n; t++) tap.buf[(tap.w + t) % tap.buf.length] = p[t]; };
  x.afterBlock = n => { tap.w = (tap.w + n) % tap.buf.length; };
});
// A delay is at least one block, so a loop through tapin~ can run in any order. In Max it is at least one
// signal vector. Only a signal delay time falls between samples.
def('tapout~', (x, a) => {
  x.in = a.length ? a.map(v => numOr(v, 0)) : [0];
  x.nsig = x.in.length;
  x.run = (I, O, n) => {
    const tap = x.from;
    for (let k = 0; k < O.length; k++) {
      if (!tap) { O[k].fill(0, 0, n); continue; }
      const { buf, w } = tap, len = buf.length;
      for (let t = 0; t < n; t++) {
        const ms = clip(I[k][t] * x.sr / 1000, VEC, len - VEC - 1) || VEC, d = x.cords[k].length ? ms : Math.trunc(ms), i = Math.floor(d), f = d - i, at = j => buf[(w + t - j + 2 * len) % len];
        O[k][t] = at(i) * (1 - f) + (f ? at(i + 1) * f : 0);
      }
    }
  };
});
def('biquad~', (x, a) => {
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  x.in = [0, ...[0, 1, 2, 3, 4].map(k => numOr(a[k], 0))];
  x.msg = (i, m) => { if (i > 0 || m.length < 5) return false; m.slice(0, 5).forEach((v, k) => x.set(k + 1, numOr(v, 0))); };
  x.run = ([p, a0, a1, a2, b1, b2], [o], n) => {
    for (let t = 0; t < n; t++) { const y = a0[t] * p[t] + a1[t] * x1 + a2[t] * x2 - b1[t] * y1 - b2[t] * y2; x2 = x1; x1 = p[t]; y2 = y1; y1 = y; o[t] = y; }
  };
});
def('slide~', (x, a) => {
  let y = 0;
  x.in = [0, numOr(a[0], 1), numOr(a[1], 1)];
  x.run = ([p, up, down], [o], n) => { for (let t = 0; t < n; t++) { const d = p[t] - y; y += d / Math.max(1, d > 0 ? up[t] : down[t]); o[t] = y; } };
});
def('rampsmooth~', (x, a) => {
  let y = 0, to = 0, inc = 0, left = 0;
  x.in = [0, numOr(a[0], 0), numOr(a[1], 0)];
  x.run = ([p, up, down], [o], n) => {
    for (let t = 0; t < n; t++) {
      if (p[t] !== to) { to = p[t]; left = Math.max(1, Math.trunc(to > y ? up[t] : down[t])); inc = (to - y) / left; }
      if (left > 0) y = --left === 0 ? to : y + inc;
      o[t] = y;
    }
  };
});
def('onepole~', (x, a) => {
  let y = 0;
  x.in = [0, numOr(a[0], 0)];
  x.run = ([p, f], [o], n) => { for (let t = 0; t < n; t++) { y = p[t] + (y - p[t]) * Math.exp(-TAU * Math.max(0, f[t]) / x.sr); o[t] = y; } };
});
def('lores~', (x, a) => {
  let y1 = 0, y2 = 0;
  x.in = [0, numOr(a[0], 0), numOr(a[1], 0)];
  x.run = ([p, f, q], [o], n) => {
    for (let t = 0; t < n; t++) {
      const r = Math.exp(0.125 * (clip(q[t], 0, 0.999999) - 1)), c1 = -2 * r * Math.cos(TAU * clip(f[t], 0, x.sr / 2) / x.sr), c2 = r * r;
      const y = (1 + c1 + c2) * p[t] - c1 * y1 - c2 * y2;
      y2 = y1; y1 = y; o[t] = y;
    }
  };
});
def('delta~', x => { let last = 0; x.in = [0]; x.run = ([p], [o], n) => { for (let t = 0; t < n; t++) { o[t] = p[t] - last; last = p[t]; } }; });
def('sah~', (x, a) => {
  let held = 0, high = false;
  x.in = [0, 0];
  x.run = ([p, g], [o], n) => { for (let t = 0; t < n; t++) { const now = g[t] > numOr(a[0], 0); if (now && !high) held = p[t]; high = now; o[t] = held; } };
});
def('snapshot~', (x, a) => {
  let v = 0, ms = time(x, a[0], 0), ev = null;
  const tick = () => { ev = x.after(Math.max(1, ms), tick); x.out(0, [v]); };
  const arm = () => { if (ev) ev.dead = true; ev = null; if (ms > 0) ev = x.after(ms, tick); };
  x.in = [0];
  x.nsig = 0;
  x.load = arm;
  x.msg = (i, m) => { if (m[0] === 'bang') x.out(0, [v]); else if (isNum(m[0])) { ms = m[0]; arm(); } };
  x.run = ([p], O, n) => { v = p[n - 1]; };
});

// -- signal: gen and output

def('gen.codebox~', x => {
  const nIn = x.box.numinlets, nOut = x.box.numoutlets;
  const g = compileGen(x.box.code || '', x.sr, nIn, nOut);
  for (const op of g.ops) if (!MEASURED_GEN.has(op)) x.eng.unmeasured.add(`gen ${op}`);
  x.in = Array(nIn).fill(0);
  x.nsig = nOut;
  x.run = g.run;
  x.msg = (i, m) => typeof m[0] === 'string' && isNum(m[1]) ? void g.setParam(m[0], m[1]) : false;
});
def('gain~', x => {
  let v = 0, amp = 0, inc = 0, left = 0;
  // 158 steps of 0.6 dB; step 128 is 0 dB, step 0 is silent
  const set = n => { v = clip(Math.trunc(n), 0, 157); const to = v === 0 ? 0 : 10 ** ((v - 128) * 0.03); left = Math.round(0.02 * x.sr); inc = (to - amp) / left; x.show(v); };
  for (const k of ['size', 'inc']) if (x.box[k] !== undefined) x.note(`gain~: ${k} is ignored`);
  x.in = [0];
  x.msg = (i, m) => { if (m[0] === 'set') { set(numOr(m[1], v)); return; } if (isNum(m[0])) set(m[0]); else if (m[0] !== 'bang') return; x.out(1, [v]); };
  x.click = n => { if (isNum(n)) x.msg(0, [n]); };
  x.run = ([p], [o], n) => { for (let t = 0; t < n; t++) { if (left > 0) { left--; amp += inc; } o[t] = p[t] * amp; } };
});
const speakers = (x, a) => {
  const chans = a.length ? a.map(v => numOr(v, 0)) : [1, 2];
  for (const c of chans) if (c !== 1 && c !== 2) x.note(`${x.name} ${c}: the player has channels 1 and 2 only`);
  x.eng.speakers++;
  x.in = chans.map(() => 0);
  x.nsig = 0;
  x.run = (I, O, n) => chans.forEach((c, k) => { const mix = x.eng.mix[c - 1]; if (mix) for (let t = 0; t < n; t++) mix[t] += I[k][t]; });
  x.msg = (i, m) => { if (m[0] === 'start' || m[0] === 'stop' || isNum(m[0])) x.eng.setDsp(m[0] === 'start' || (isNum(m[0]) && m[0] !== 0)); };
};
def('dac~', speakers);
def('ezdac~', x => { speakers(x, []); x.click = () => x.eng.setDsp(!x.eng.dsp); x.isDsp = true; });

// Boxes that only draw. Nothing downstream of them would sound different.
const DISPLAY = new Set(['comment', 'panel', 'scope~', 'meter~', 'levelmeter~', 'spectroscope~', 'live.meter~', 'live.scope~']);

// ---- the engine

class Engine {
  /** Throws an Error when the patch cannot run: a signal loop, or bad gen code. */
  constructor(doc, sr, { autostart = true } = {}) {
    this.sr = sr;
    this.now = 0; // samples rendered
    this.clock = 0; // the time of the event being run
    this.queue = []; // events by time
    this.dsp = true;
    this.depth = 0;
    this.overflow = false; // the current message chain is being abandoned
    this.mix = [new Float64Array(VEC), new Float64Array(VEC)];
    this.speakers = 0;
    this.peak = 0;
    this.nodes = [];
    this.unsupported = new Set();
    this.unmeasured = new Set(); // known, but never compared with Max
    this.notes = new Set();
    this.told = new Set(); // notes already reported
    this.changes = new Map(); // box path to what the page should draw
    this.prints = [];
    this.build(doc.patcher);
    this.order = this.sortSignals();
    for (const x of this.nodes) if (x.load) this.guard(x.load);
    this.started = [];
    if (autostart) this.startClocks();
  }

  build(root) {
    const patchers = [];
    const visit = (p, prefix, parent) => {
      const boxes = p.boxes.map(w => w.box), byId = new Map(boxes.map(b => [b.id, b]));
      const ports = k => boxes.filter(b => b.maxclass === k).sort((a, b) => a.patching_rect[0] - b.patching_rect[0]);
      const cords = new Map();
      for (const { patchline: l } of p.lines) {
        const d = byId.get(l.destination[0]);
        if (!d || !byId.has(l.source[0])) continue;
        const key = l.source.join(' ');
        if (!cords.has(key)) cords.set(key, []);
        cords.get(key).push({ box: d, inlet: l.destination[1] });
      }
      for (const cs of cords.values()) cs.sort((a, b) => b.box.patching_rect[0] - a.box.patching_rect[0] || b.box.patching_rect[1] - a.box.patching_rect[1] || b.inlet - a.inlet);
      const here = { parent, cords, inlets: ports('inlet'), outlets: ports('outlet'), subs: new Map(), nodes: new Map(), box: null };
      patchers.push(here);
      for (const b of boxes) {
        const path = prefix + b.id, { name, args, attrs } = b.maxclass === 'newobj' ? parseObject(b.text || '') : { name: b.maxclass, args: Object.assign([], { float: [] }), attrs: new Map() };
        if (name === 'inlet' || name === 'outlet' || DISPLAY.has(name)) continue;
        if (b.patcher && (name === 'p' || name === 'patcher')) {
          const sub = visit(b.patcher, path + '/', here);
          sub.box = b;
          here.subs.set(b.id, sub);
        } else if (!Object.hasOwn(OBJECTS, name)) this.unsupported.add(name || '(empty box)');
        else here.nodes.set(b.id, this.addNode(name, args, attrs, b, path));
      }
      return here;
    };
    visit(root, '', null);
    // Follow a cord through subpatcher ports to the boxes it reaches.
    const reach = (p, key, out, depth = 0) => {
      if (depth > 1000) return out;
      for (const { box, inlet } of p.cords.get(key) || []) {
        const sub = p.subs.get(box.id), node = p.nodes.get(box.id);
        if (sub) { if (sub.inlets[inlet]) reach(sub, sub.inlets[inlet].id + ' 0', out, depth + 1); }
        else if (box.maxclass === 'outlet') { if (p.parent) reach(p.parent, p.box.id + ' ' + p.outlets.indexOf(box), out, depth + 1); }
        else if (node) out.push({ node, inlet });
      }
      return out;
    };
    for (const p of patchers) {
      for (const [id, x] of p.nodes) {
        for (let k = 0; k < Math.max(x.box.numoutlets, x.nsig); k++) {
          const dests = reach(p, id + ' ' + k, []);
          if (k >= x.nsig) x.dests[k] = dests;
          for (const d of dests) {
            d.node.fed = true;
            if (k < x.nsig && d.inlet < d.node.in.length) d.node.cords[d.inlet].push({ node: x, buf: x.outs[k] });
            if (x.tap) d.node.from = x.tap;
          }
        }
      }
    }
  }

  addNode(name, args, attrs, box, path) {
    const eng = this;
    const x = {
      eng, name, attrs, box, path, sr: this.sr, in: [], nsig: null, dests: [], fed: false,
      out(k, m) {
        const ds = x.dests[k];
        if (!ds) return;
        if (eng.depth === 0) eng.overflow = false;
        if (eng.depth >= MAX_DEPTH) { eng.overflow = true; eng.notes.add(`stack overflow at ${name}: a control loop never ends`); }
        eng.depth++;
        // Every level must stop: in a loop with two cords, one level that goes on doubles the work.
        try { for (const d of ds) { if (eng.overflow) break; eng.deliver(d.node, d.inlet, m); } } finally { eng.depth--; }
      },
      after: (ms, f) => eng.at(eng.clock + ms * eng.sr / 1000, f),
      set: (k, v) => { x.consts[k].fill(v); },
      show: v => eng.change(path, { v }),
      showText: text => eng.change(path, { text }),
      flash: () => eng.change(path, { flash: true }),
      note: text => eng.notes.add(text),
    };
    OBJECTS[name](x, args);
    if (!MEASURED.has(name) && !APPROXIMATE.has(name)) this.unmeasured.add(name);
    for (const k of attrs.keys()) this.notes.add(`${name}: @${k} is ignored`);
    if (x.nsig === null) x.nsig = x.run ? 1 : 0;
    x.outs = Array.from({ length: x.nsig }, () => new Float64Array(VEC));
    x.consts = x.in.map(v => new Float64Array(VEC).fill(v));
    x.cords = x.in.map(() => []);
    this.nodes.push(x);
    return x;
  }

  /** Signal boxes with sources first. */
  sortSignals() {
    const order = [], mark = new Map();
    const visit = (x, trail) => {
      if (mark.get(x) === 2) return;
      if (mark.get(x) === 1) throw new Error(`Max cannot run this signal loop: ${[...trail.slice(trail.indexOf(x)), x].map(y => y.name).join(' to ')}. Loop inside gen, or through tapin~ and tapout~.`);
      mark.set(x, 1);
      for (const cs of x.cords) for (const c of cs) visit(c.node, [...trail, x]);
      mark.set(x, 2);
      if (x.run) order.push(x);
    };
    for (const x of this.nodes) visit(x, []);
    // What each inlet reads: its constant, its one source, or a sum.
    for (const x of order) {
      x.sums = [];
      x.reads = x.cords.map((cs, k) => {
        if (cs.length < 2) return cs.length ? cs[0].buf : x.consts[k];
        const sum = { to: new Float64Array(VEC), bufs: cs.map(c => c.buf) };
        x.sums.push(sum);
        return sum.to;
      });
    }
    return order;
  }

  /** Switch on each toggle that drives a metro and has no cord into it: the click that starts such a patch in Max. */
  startClocks() {
    for (const x of this.nodes) {
      if (x.name !== 'toggle' || x.fed || x.isOn() || !x.dests[0].some(d => d.node.name === 'metro' && d.inlet === 0)) continue;
      this.started.push(x.path);
      this.guard(x.click);
    }
  }

  guard(f) { this.depth = 0; f(); }
  deliver(x, inlet, m) {
    if (x.msg && x.msg(inlet, m) !== false) return;
    if (inlet < x.in.length && isNum(m[0])) x.set(inlet, m[0]);
  }
  broadcast(name, m) { for (const x of this.nodes) if (x.receives !== undefined && x.receives === name) x.out(0, m); }
  print(s) { this.prints.push(s); if (this.prints.length > 200) this.prints.shift(); }
  change(path, c) { this.changes.set(path, { ...this.changes.get(path), ...c }); }
  setDsp(on) { this.dsp = on; for (const x of this.nodes) if (x.isDsp) x.show(on ? 1 : 0); }

  at(time, run) {
    const ev = { time, run, dead: false }, q = this.queue;
    let i = q.length;
    while (i > 0 && q[i - 1].time > time) i--;
    q.splice(i, 0, ev);
    return ev;
  }

  /** The page: a click on, or a value for, the box at path. */
  input(path, value) {
    const x = this.nodes.find(y => y.path === path);
    this.clock = this.now;
    if (x && x.click) this.guard(() => x.click(value));
  }

  /** Render n samples, clipped to [-1, 1] as a sound card would. */
  process(left, right, n) {
    let events = 0;
    for (let done = 0; done < n;) {
      const q = this.queue;
      while (q.length && q[0].time <= this.now) {
        const ev = q.shift();
        if (ev.dead) continue;
        if (++events > MAX_EVENTS) { this.queue = []; this.notes.add('too many events at once: the clocks were stopped'); break; }
        this.clock = ev.time;
        this.guard(ev.run);
      }
      let m = Math.min(n - done, VEC);
      if (this.queue.length) m = Math.max(1, Math.min(m, Math.ceil(this.queue[0].time - this.now)));
      this.clock = this.now;
      const [l, r] = this.mix;
      l.fill(0); r.fill(0);
      if (this.dsp) {
        for (const x of this.order) {
          for (const { to, bufs } of x.sums) { to.set(bufs[0]); for (let k = 1; k < bufs.length; k++) { const b = bufs[k]; for (let t = 0; t < m; t++) to[t] += b[t]; } }
          x.run(x.reads, x.outs, m);
        }
        for (const x of this.order) if (x.afterBlock) x.afterBlock(m);
      }
      for (let t = 0; t < m; t++) {
        const a = clip(l[t], -1, 1) || 0, b = clip(r[t], -1, 1) || 0; // || 0: NaN is silence
        left[done + t] = a; right[done + t] = b;
        this.peak = Math.max(this.peak, Math.abs(a), Math.abs(b));
      }
      done += m;
      this.now += m;
    }
  }

  /** Where this patch may sound different in Max, for the page. */
  caveats() {
    const out = [], early = ['metro', 'line~'].filter(n => this.nodes.some(x => x.name === n));
    if (this.unmeasured.size) out.push(`Not compared with Max: ${[...this.unmeasured].join(', ')}. The player follows their Max reference pages.`);
    const near = [...APPROXIMATE].filter(n => this.nodes.some(x => x.name === n));
    if (near.length) out.push(`${near.join(', ')}: level and phase match Max; the rounding of the corners differs.`);
    if (early.length) out.push(`${early.join(' and ')}: starts on the exact sample here; Max waits for a signal vector.`);
    return out;
  }

  /** What changed since the last report, for the page. */
  report() {
    const notes = [...this.notes].filter(n => !this.told.has(n));
    for (const n of notes) this.told.add(n);
    const r = { peak: this.peak, changes: [...this.changes], prints: this.prints, notes };
    this.peak = 0; this.changes = new Map(); this.prints = []; this.notes = new Set();
    return r;
  }
}

if (typeof registerProcessor === 'function') {
  registerProcessor('maxpat-player', class extends AudioWorkletProcessor {
    constructor({ processorOptions: { doc } }) {
      super();
      this.engine = null;
      this.since = 0;
      this.port.onmessage = ({ data }) => {
        if (data.stop) this.engine = null;
        else if (this.engine) this.engine.input(data.path, data.value);
      };
      try {
        const e = this.engine = new Engine(doc, sampleRate);
        this.port.postMessage({ ready: true, unsupported: [...e.unsupported], caveats: e.caveats(), started: e.started, speakers: e.speakers, ...e.report() });
      } catch (err) { this.port.postMessage({ error: err.message }); }
    }
    process(inputs, [[left, right]]) {
      if (!this.engine) return false;
      try {
        this.engine.process(left, right, left.length);
        if ((this.since += left.length) >= sampleRate / 30) { this.since = 0; this.port.postMessage(this.engine.report()); }
        return true;
      } catch (err) { this.port.postMessage({ error: err.message }); this.engine = null; return false; }
    }
  });
}
if (typeof module === 'object') module.exports = { Engine, OBJECTS, MEASURED, MEASURED_GEN, APPROXIMATE, compileGen, atoms };
}
