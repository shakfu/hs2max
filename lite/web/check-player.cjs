// Check player.js without a browser. Usage: node lite/web/check-player.cjs   (make test-player)
// Every channel of test/data/probe-vectors.json must match what Max recorded;
// the control objects, the scheduler and the patch wiring have cases below.
const fs = require('fs'), path = require('path');
const { Engine, OBJECTS, MEASURED, MEASURED_GEN, APPROXIMATE, compileGen } = require('./player.js');
const SR = 48000;
let failed = 0, passed = 0;
const check = (name, ok, detail = '') => { if (ok) passed++; else { failed++; console.log(`FAIL ${name} ${detail}`); } };
const same = (name, got, want) => check(name, JSON.stringify(got) === JSON.stringify(want), `\n     got  ${JSON.stringify(got)}\n     want ${JSON.stringify(want)}`);

// A patcher from [id, text or box, x, y] and ['a:0', 'b:1'] cords.
function patcher(boxes, cords) {
  return {
    boxes: boxes.map(([id, b, x = 0, y = 0], i) => ({ box: { id, maxclass: 'newobj', numinlets: 9, numoutlets: 9, patching_rect: [x, y || i, 50, 22], ...(typeof b === 'string' ? { text: b } : b) } })),
    lines: cords.map(([s, d]) => ({ patchline: { source: [s.split(':')[0], +(s.split(':')[1] || 0)], destination: [d.split(':')[0], +(d.split(':')[1] || 0)] } })),
  };
}
const engine = (boxes, cords, opts) => new Engine({ patcher: patcher(boxes, cords) }, SR, opts);
function render(e, n) { const l = new Float32Array(n), r = new Float32Array(n); for (let i = 0; i < n; i += 128) e.process(l.subarray(i, i + 128), r.subarray(i, i + 128), Math.min(128, n - i)); return [l, r]; }
// Send messages to one object and list what its outlets print, in order.
function talk(text, outlets, sends, ms = 0) {
  const e = engine([['x', text], ...Array.from({ length: outlets }, (_, k) => ['p' + k, `print ${k}`])], Array.from({ length: outlets }, (_, k) => ['x:' + k, 'p' + k]));
  const x = e.nodes[0];
  e.report();
  for (const [inlet, ...m] of sends) e.deliver(x, inlet, m);
  render(e, Math.round(ms * SR / 1000));
  return e.report().prints;
}

// ---- Max recordings

const vectors = JSON.parse(fs.readFileSync(path.join(__dirname, '../../test/data/probe-vectors.json'), 'utf8'));
const MSP = { add: '+~', sub: '-~', mul: '*~', div: '/~', min: 'minimum~', max: 'maximum~', tanh: 'tanh~', abs: 'abs~', sqrt: 'sqrt~', mtof: 'mtof~', clip: 'clip~', gt: '>~', lt: '<~', eq: '==~', neq: '!=~', selector: 'selector~', cycle: 'cycle~', phasor: 'phasor~', noise: 'noise~', delay: 'delay~', biquad: 'biquad~', slide: 'slide~', log: 'log~', sin: 'sinx~', cos: 'cosx~', tan: 'tanx~', pow: 'pow~', trunc: 'trunc~', mstosamps: 'mstosamps~' };
// The recorded inputs, and a tap that keeps every sample: dac~ would clip.
let taped = [];
const measured = new Set(['gen.codebox~']), measuredGen = new Set();
OBJECTS['probe-in~'] = (x, [k]) => { let t = 0; x.run = (I, [o], n) => { for (let i = 0; i < n; i++) o[i] = vectors.inputs[k - 1][t++] ?? 0; }; };
OBJECTS['probe-out~'] = x => { x.in = [0]; x.nsig = 0; x.run = ([p], O, n) => { taped.push(...p.subarray(0, n)); }; };
const isConst = (ch, id) => ch.graph.nodes.find(g => g.id === id).op === 'const';
for (const ch of vectors.channels) {
  const boxes = [1, 2, 3].map(k => ['in' + k, `probe-in~ ${k}`]), cords = [];
  boxes.push(['tape', 'probe-out~']);
  if (ch.backend === 'gen') {
    for (const op of compileGen(ch.genexpr, SR, 3, ch.graph.outputs.length).ops) measuredGen.add(op);
    boxes.push(['gen', { maxclass: 'gen.codebox~', code: ch.genexpr.replace(/\n/g, '\r\n'), numinlets: 3, numoutlets: ch.graph.outputs.length }]);
    cords.push(['in1', 'gen:0'], ['in2', 'gen:1'], ['in3', 'gen:2'], ['gen:' + ch.output, 'tape']);
  } else {
    const src = {};
    for (const g of ch.graph.nodes) {
      const id = src[g.id] = g.op === 'input' ? 'in' + g.index : 'n' + g.id;
      if (g.op === 'input') continue;
      // constant minus or over signal is !-~ or !/~ in the recorded patch, with the inlets reversed
      if (g.op === 'pow') { boxes.push([id, MSP.pow]); cords.push([src[g.args[1]], `${id}:0`], [src[g.args[0]], `${id}:1`]); continue; } // the exponent is at the left
      const reversed = (g.op === 'sub' || g.op === 'div') && isConst(ch, g.args[0]) && !isConst(ch, g.args[1]);
      if (reversed) { boxes.push([id, '!' + MSP[g.op]]); cords.push([src[g.args[1]], `${id}:0`], [src[g.args[0]], `${id}:1`]); continue; }
      boxes.push([id, g.op === 'const' ? `sig~ ${g.value}` : MSP[g.op] + (g.op === 'delay' ? ` ${g.samples} ${g.samples}` : g.op === 'selector' ? ` ${g.args.length - 1}` : '')]);
      (g.args || []).forEach((a, k) => cords.push([src[a], `${id}:${k}`]));
    }
    cords.push([src[ch.graph.outputs[ch.output]], 'tape']);
  }
  if (ch.backend === 'msp') for (const [, b] of boxes) if (!b.startsWith('probe-')) measured.add(b.split(' ')[0]);
  taped = [];
  render(engine(boxes, cords), vectors.length);
  const bad = ch.expect === 'exact'
    ? ch.recorded.findIndex((w, i) => { const g = taped[i]; return !(Math.abs(w - g) <= 1e-4 * Math.max(1, Math.abs(w))); })
    : taped.every(v => v >= ch.expect.range[0] && v <= ch.expect.range[1]) && new Set(taped).size > 1 ? -1 : 0;
  check(`recording ${ch.name}`, bad < 0 && taped.length === vectors.length, `sample ${bad}: got ${taped[bad]}, Max ${ch.recorded[bad]}`);
}

// Objects with memory, which the player probe sends one message: that does not show the rest of what they do.
const ONE_VALUE = new Set(['loadmess', 'int', 'float', 'change', 'split', 'random', 'counter']);
// The player probe (app/PlayerProbe.hs): Max and the player run one patch, and each
// channel of record~ must match. A channel is named by the boxes that lead to it.
{
  const data = path.join(__dirname, '../../test/data'), doc = JSON.parse(fs.readFileSync(path.join(data, 'player-probe.maxpat'), 'utf8'));
  const wav = fs.readFileSync(path.join(data, 'player-probe.wav')); // written by trim_probe.py: a 44-byte header, then float32
  const n = wav.readUInt16LE(22), rate = wav.readUInt32LE(24), frames = (wav.length - 44) / 4 / n;
  const max = Array.from({ length: n }, (_, c) => Array.from({ length: frames }, (_, t) => wav.readFloatLE(44 + 4 * (t * n + c))));
  const got = Array.from({ length: n }, () => []);
  OBJECTS['record~'] = x => { x.in = Array(n).fill(0); x.nsig = 0; x.run = (I, O, m) => I.forEach((b, c) => got[c].push(...b.subarray(0, m))); };
  const e = new Engine(doc, rate);
  render(e, 8192);
  const boxes = new Map(doc.patcher.boxes.map(({ box: b }) => [b.id, b])), lines = doc.patcher.lines.map(l => l.patchline);
  const rec = [...boxes.values()].find(b => /^record~/.test(b.text)).id, stim = lines.find(l => l.destination[0] === rec && l.destination[1] === 0).source[0];
  const chain = id => id === stim ? [] : [...new Set(lines.filter(l => l.destination[0] === id).flatMap(l => chain(l.source[0]))), boxes.get(id)];
  const label = b => b.code ? b.code.replace(/unused_in\d = in\d;/g, '').trim().replace(/\s+/g, ' ') : b.text || `${b.maxclass} ${['size', 'mult', 'min', 'minimum', 'maximum', 'floatoutput'].filter(k => k in b).map(k => `@${k} ${b[k]}`).join(' ')}`.trim();
  const rise = c => c.findIndex(v => v > 0.5), from = rise(max[0]), at = rise(got[0]);
  for (let c = 1; c < n; c++) {
    const l = lines.find(l => l.destination[0] === rec && l.destination[1] === c), used = chain(l.source[0]);
    const name = used.length ? used.map(label).join(' > ') : `stimulus ${l.source[1] + 1}`;
    const want = max[c].slice(from), mine = got[c].slice(at, at + want.length);
    if (used.some(b => APPROXIMATE.has((b.text || '').split(' ')[0]))) {
      // One 100 Hz period, less its mean. The corners of saw~, rect~ and tri~, and saw~'s slow drift, may differ.
      if (!used.some(b => b.text === '*~ 0.1')) continue;
      const flat = xs => { const w = xs.slice(100, 580), m = w.reduce((a, v) => a + v, 0) / 480; return w.map(v => v - m); };
      const a = flat(want), b = flat(mine), near = a.filter((v, t) => Math.abs(v - b[t]) < 0.06).length;
      check(`player probe: ${name}`, near > 0.9 * 480, `${near} of 480 samples are near`);
      continue;
    }
    const bad = want.findIndex((w, t) => !(w === mine[t] || (Number.isNaN(w) && Number.isNaN(mine[t])) || Math.abs(w - mine[t]) <= 1e-4 * Math.max(1, Math.abs(w))));
    check(`player probe: ${name}`, bad < 0, `sample ${bad}: got ${mine.slice(bad, bad + 4)}, Max ${want.slice(bad, bad + 4)}`);
    if (bad >= 0) continue;
    for (const b of used) {
      if (b.code) for (const op of compileGen(b.code, rate, 3, 1).ops) measuredGen.add(op);
      else if (b.text && !ONE_VALUE.has(b.text.split(' ')[0])) measured.add(b.text.split(' ')[0]);
    }
  }
  delete OBJECTS['record~'];
}
same('MEASURED lists the recorded objects', [...MEASURED].sort(), [...measured].sort());
same('MEASURED_GEN lists the recorded gen operators', [...MEASURED_GEN].sort(), [...measuredGen].sort());

// ---- control objects

same('trigger fires right to left', talk('trigger b i f', 3, [[0, 2.5]]), ['2: 2.5', '1: 2', '0: bang']);
same('select', talk('select 0 4', 3, [[0, 4], [0, 0], [0, 7]]), ['1: bang', '0: bang', '2: 7']);
same('route', talk('route a 5', 3, [[0, 'a', 1, 2], [0, 5], [0, 'b']]), ['0: 1 2', '1: bang', '2: b']);
same('pack', talk('pack 0 0.5', 1, [[1, 7.5], [0, 3.9], [0, 1, 2]]), ['0: 3 7.5', '0: 1 2']);
same('unpack', talk('unpack 0 0.5 x', 3, [[0, 1.5, 2.5, 'q']]), ['2: q', '1: 2.5', '0: 1']);
same('+ is int without a float argument', talk('+ 60', 1, [[0, 1.9], [1, 2], [0, 'bang']]), ['0: 61', '0: 3']);
same('+ with a float argument', talk('+ 0.5', 1, [[0, 1]]), ['0: 1.5']);
same('/ of ints, and by 0', talk('/ 2', 1, [[0, 7], [1, 0], [0, 7]]), ['0: 3', '0: 7']);
same('counter 2', talk('counter 2', 1, [[0, 'bang'], [0, 'bang'], [0, 'bang'], [0, 'bang']]), ['0: 0', '0: 1', '0: 2', '0: 0']);
same('counter carry', talk('counter 1', 3, [[0, 'bang'], [0, 'bang'], [0, 'bang']]), ['0: 0', '2: 1', '0: 1', '2: 0', '0: 0']);
same('counter 2 0 2 goes both ways', talk('counter 2 0 2', 1, Array(6).fill([0, 'bang'])), [0, 1, 2, 1, 0, 1].map(v => '0: ' + v));
same('gate starts closed', talk('gate 2', 2, [[1, 5], [0, 2], [1, 5]]), ['1: 5']);
same('change', talk('change', 3, [[0, 0], [0, 3], [0, 3], [0, 0]]), ['1: 1', '0: 3', '2: 1', '0: 0']);
same('mtof', talk('mtof', 1, [[0, 69], [0, 60]]), ['0: 440', '0: 261.625565']);
same('scale with int and float ranges', [...talk('scale 0 127 0 10', 1, [[0, 64]]), ...talk('scale 0 100 0. 1.', 1, [[0, 50]])], ['0: 5', '0: 0.5']);
same('metro 10 for 35 ms', talk('metro 10', 1, [[0, 1]], 35), Array(4).fill('0: bang'));
same('delay restarts', talk('delay 10', 1, [[0, 'bang'], [0, 'bang']], 50), ['0: bang']);
same('zl.lookup counts from 0; the list alone sends nothing', talk('zl.lookup', 1, [[1, 60, 64, 67], [0, 0], [0, 2], [0, 3], [0, 2, 1]]), ['0: 60', '0: 67', '0: 67 64']);
{
  const long = Array.from({ length: 300 }, (_, k) => k), at = text => talk(text, 1, [[1, ...long], [0, 255], [0, 299]]);
  same('zl.lookup holds 256 items, or @zlmaxsize', [at('zl.lookup'), at('zl.lookup @zlmaxsize 300')], [['0: 255'], ['0: 255', '0: 299']]);
}
{
  const e = engine([['l', 'loadmess ' + Array.from({ length: 300 }, (_, k) => k).join(' ')], ['p', 'print']], [['l', 'p']]), { prints, notes } = e.report();
  same('loadmess sends 256 items, as Max does', [prints[0].split(' ').length - 1, notes.length], [256, 1]);
}
same('makenote', talk('makenote 100 10', 2, [[0, 60]], 20), ['1: 100', '0: 60', '1: 0', '0: 60']);
same('line reaches its target', talk('line 0 10', 2, [[0, 100, 20]], 30), ['0: 0', '0: 50', '0: 100', '1: bang']);
same('message arguments, commas', (() => { const e = engine([['m', { maxclass: 'message', text: 'note $1, 7' }], ['p', 'print']], [['m', 'p']]); e.deliver(e.nodes[0], 0, [3]); return e.report().prints; })(), ['print: note 3', 'print: 7']);
{
  const e = engine([['m', { maxclass: 'message', text: '; tune 5' }], ['r', 'r tune'], ['s', 's tune'], ['p', 'print']], [['r', 'p']]);
  e.input('m'); e.deliver(e.nodes[2], 0, [6]);
  same('send, receive, and ; in a message', e.report().prints, ['print: 5', 'print: 6']);
}

// ---- box attributes and times

const uses = (box, ...sent) => {
  const e = engine([['x', box], ['p', 'print']], [['x', 'p']]);
  for (const v of sent) e.deliver(e.nodes[0], 0, [v]);
  const { prints, notes } = e.report();
  return [prints.map(s => s.replace('print: ', '')), notes];
};
same('slider size', uses({ maxclass: 'slider', size: 1000 }, 900, 5000), [['900', '999'], []]);
same('slider and dial default to 0..127', [uses({ maxclass: 'slider' }, 900), uses({ maxclass: 'dial' }, -3)], [[['127'], []], [['0'], []]]);
same('dial mult and min', uses({ maxclass: 'dial', size: 11, mult: 10, min: 5 }, 3, 99), [['35', '105'], []]);
same('number minimum and maximum', uses({ maxclass: 'number', minimum: 2, maximum: 10 }, 900, 1), [['10', '2'], []]);
same('flonum maximum, and <none>', uses({ maxclass: 'flonum', minimum: '<none>', maximum: 0.5 }, 0.75, -9.5), [['0.5', '-9.5'], []]);
same('floatoutput', uses({ maxclass: 'slider', floatoutput: 1, size: 1 }, 0.25, 3), [['0.25', '1'], []]);
{
  const e = engine([['m', 'metro @interval 20 @active 1'], ['p', 'print']], [['m', 'p']]);
  render(e, 48 * 50);
  const { prints, notes } = e.report();
  same('metro @interval', [prints.length, notes], [3, []]);
}
for (const [box, inlet] of [['metro 4n', 1], ['metro @interval 4n', 1], ['delay 4n', 1], ['makenote 100 4n', 2]]) {
  const e = engine([['x', box]], []), first = e.report().notes.length;
  e.deliver(e.nodes[0], inlet, ['8n']);
  same(`${box}: tempo-relative times are noted`, [first, e.report().notes.length], [1, 1]);
}

// ---- caveats

same('a patch of recorded objects has no caveats', engine([['a', 'cycle~ 440'], ['b', '*~ 0.5']], [['a', 'b']]).caveats(), []);
{
  const e = engine([['m', 'metro 10'], ['l', 'line~'], ['g', { maxclass: 'gen.codebox~', code: 'out1 = in1 > 0 ? wrap(in1, 0, 1) : 0;', numinlets: 1, numoutlets: 1 }]], []);
  same('caveats name unmeasured objects and clocks', [[...e.unmeasured].sort(), e.caveats().length], [['line~', 'metro'], 2]);
}

// ---- wiring

same('fan-out runs right to left, then bottom to top', (() => {
  const e = engine([['b', { maxclass: 'button' }, 0, 1], ['p1', 'print left', 0, 50], ['p2', 'print high', 90, 50], ['p3', 'print low', 90, 80]], [['b', 'p1'], ['b', 'p2'], ['b', 'p3']]);
  e.input('b'); return e.report().prints;
})(), ['low: bang', 'high: bang', 'left: bang']);
{
  const inner = patcher([['o2', { maxclass: 'outlet' }, 90], ['i2', { maxclass: 'inlet' }, 90], ['i1', { maxclass: 'inlet' }, 10], ['o1', { maxclass: 'outlet' }, 10], ['t', '*~ 0.5'], ['add', '+ 1']], [['i1', 't'], ['t', 'o1'], ['i2', 'add'], ['add', 'o2']]);
  const e = engine([['s', 'sig~ 0.8'], ['f', { maxclass: 'number' }], ['p', { text: 'p fx', patcher: inner }], ['d', 'dac~ 1 2'], ['pr', 'print']], [['s', 'p:0'], ['f', 'p:1'], ['p:0', 'd:1'], ['p:1', 'pr']]);
  e.input('f', 4);
  const [l, r] = render(e, 128);
  same('subpatcher ports are numbered by x', [l[5], +r[5].toFixed(6), e.report().prints], [0, 0.4, ['print: 5']]);
}
{
  const e = engine([['m', 'metro 10'], ['c', 'click~'], ['d', 'dac~ 1']], [['m', 'c'], ['c', 'd']]);
  e.deliver(e.nodes[0], 0, [1]);
  const [l] = render(e, 1000);
  same('metro is sample accurate', [...l.keys()].filter(i => l[i]), [0, 480, 960]);
}
{
  const e = engine([['l', 'line~'], ['p', 'print'], ['d', 'dac~ 1']], [['l', 'd'], ['l:1', 'p']]);
  e.deliver(e.nodes[0], 0, [1, 10]);
  const [l] = render(e, 1024);
  same('line~ ramps, then bangs once', [+l[239].toFixed(4), l[479], l[1000], e.report().prints], [0.5, 1, 1, ['print: bang']]);
}
{
  const e = engine([['c', 'click~'], ['i', 'tapin~ 100'], ['o', 'tapout~ 10'], ['g', '*~ 0.5'], ['d', 'dac~ 1']], [['c', 'i'], ['i', 'o'], ['o', 'g'], ['g', 'i'], ['o', 'd']]);
  e.deliver(e.nodes[0], 0, ['bang']);
  const [l] = render(e, 1500);
  same('an echo loops through tapin~ and tapout~', [...l.keys()].filter(i => l[i]).map(i => [i, l[i]]), [[480, 1], [960, 0.5], [1440, 0.25]]);
}
{
  const e = engine([['a', 'sig~ 0.25'], ['b', 'sig~ 3'], ['d', 'dac~ 1 2']], [['a', 'd:0'], ['a', 'd:0'], ['b', 'd:1']]);
  const [l, r] = render(e, 128);
  same('cords into one inlet add; output clips at 1', [l[9], r[9]], [0.5, 1]);
}
{
  const boxes = [['t', { maxclass: 'toggle' }], ['u', { maxclass: 'toggle' }], ['m', 'metro 10'], ['p', 'print']], cords = [['t', 'm'], ['u', 'p']];
  same('Play switches on the toggle that drives a metro, and no other', engine(boxes, cords).started, ['t']);
  same('a toggle with a cord into it is left alone', engine([...boxes, ['b', { maxclass: 'button' }]], [...cords, ['b', 't']]).started, []);
}
{
  const e = engine([['a', 'adc~ 1'], ['x', 'myext 1'], ['s', 'scope~'], ['c', 'cycle~ 440 @buffer foo']], [['a', 'x']]);
  same('unknown boxes are listed; display boxes are not', [[...e.unsupported], e.report().notes], [['adc~', 'myext'], ['cycle~: @buffer is ignored']]);
}
{
  const e = engine([['a', '+ 1'], ['b', '+ 1']], [['a', 'b'], ['b', 'a']]);
  e.deliver(e.nodes[0], 0, [0]);
  check('an endless control loop stops', e.report().notes.some(n => n.startsWith('stack overflow')));
}
{
  const e = engine([['a', 't b b'], ['m', 'metro 10'], ['p', 'print']], [['m', 'a'], ['a:0', 'a'], ['a:1', 'a'], ['m', 'p']]);
  let sent = 0;
  const deliver = e.deliver;
  e.deliver = function (...args) { if (++sent > 1e5) throw new Error('the loop does not end'); return deliver.apply(this, args); };
  let error = '', notes = [];
  try {
    e.deliver(e.nodes[1], 0, [1]);
    for (let k = 0; k < 10; k++) { render(e, 480); notes.push(...e.report().notes); }
  } catch (err) { error = err.message; }
  same('a control loop with two cords stops, and is noted once', [error, notes.length], ['', 1]);
  check('the clock outlives the loop', e.queue.length === 1);
}
{
  const e = engine([['b', 'delay 0']], [['b', 'b']]);
  e.deliver(e.nodes[0], 0, ['bang']); render(e, 128);
  check('an endless zero delay stops', e.report().notes.some(n => n.startsWith('too many events')));
}
const throws = (name, f, re) => { let msg = 'nothing thrown'; try { f(); } catch (e) { msg = e.message; } check(name, re.test(msg), msg); };
throws('a signal loop is refused', () => engine([['a', '+~'], ['b', '*~ 0.5']], [['a', 'b'], ['b', 'a']]), /signal loop: \+~ to \*~ to \+~/);

{
  const at = (x, o) => +render(engine([['s', `sig~ ${x}`], ['x', o], ['d', 'dac~ 1']], [['s', 'x'], ['x', 'd']]), 128)[0][9].toFixed(4);
  same('sinx~, cosx~, tanx~, log~ and mstosamps~', [at(0.25, 'sinx~'), at(0.25, 'cosx~'), at(0.25, 'tanx~'), at(1.5, 'log~'), at(1.5, 'log~ 2'), at(0, 'log~'), at(0.01, 'mstosamps~')], [0.2474, 0.9689, 0.2553, 0.4055, 0.585, 0, 0.48]);
}

// ---- gen code written by hand

const gen = (code, nIn = 1, nOut = 1) => engine([['s', 'sig~ 0.25'], ['g', { maxclass: 'gen.codebox~', code, numinlets: nIn, numoutlets: nOut }], ['d', 'dac~ 1']], [['s', 'g'], ['g', 'd']]);
const genOut = code => +render(gen(code), 128)[0][100].toFixed(6);
same('gen precedence', genOut('out1 = 1 - in1 * 2 - 0.25;'), 0.25);
same('gen ternary, comparison, comments', genOut('// c\nout1 = in1 > 0.2 && !(in1 == 1) ? 0.5 : -1; /* d */'), 0.5);
same('gen if and else', genOut('x = 0; if (in1 > 1) { x = 1; } else x = 0.75; out1 = x;'), 0.75);
same('gen Param and +=', genOut('Param g(2, min=0, max=4); y = in1; y += 0.1; out1 = y * g;'), 0.7);
same('gen fractional Delay read', genOut('Delay d(10); History n(0); d.write(n); out1 = (n - d.read(1.5)) / 2; n = n + 1;'), 0.75);
throws('gen names its unknown operator and line', () => gen('x = 1;\nout1 = frobnicate(in1);'), /gen~ line 2: the player has no gen operator frobnicate/);
throws('gen refuses an undefined name', () => gen('out1 = constructor;'), /constructor is not defined/);
throws('gen refuses an inherited name as an operator', () => gen('out1 = toString(1);'), /no gen operator toString/);

// ---- docs

{
  const text = fs.readFileSync(path.join(__dirname, '../README.md'), 'utf8').split('### Playing a patch')[1];
  const listed = new Set([...text.split('\n').filter(l => l.startsWith('| ')).join('\n').matchAll(/`([^`]+)`/g)].map(m => m[1].replace(/\\/g, '')));
  const short = { del: 'delay', t: 'trigger', sel: 'select', i: 'int', f: 'float', s: 'send', r: 'receive' };
  const names = new Set(Object.keys(OBJECTS).filter(n => !n.startsWith('probe-')).map(n => short[n] || n));
  same('lite/README.md lists the objects', [[...names].filter(n => !listed.has(n)), [...listed].filter(n => n !== 'p' && !names.has(n))], [[], []]);
}

console.log(`${passed} player checks passed, ${failed} failed`);
process.exit(failed ? 1 : 0);
