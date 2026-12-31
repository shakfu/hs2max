// Run every example of index.html, and of examples/lite, through the built
// browser compiler, then play the patch for a second with player.js.
// Usage: node lite/web/check.cjs build/web   (make test-web)
// "bad" must fail with its three errors; the others must build and play.
const fs = require('fs'), path = require('path');
const web = path.resolve(process.argv[2] || 'build/web');
const html = fs.readFileSync(path.join(web, 'index.html'), 'utf8');
const src = html.slice(html.indexOf('const EXAMPLES = {'), html.indexOf('\n{\nconst $ ='));
const { EXAMPLES, MAIN } = new Function(src + '; return { EXAMPLES, MAIN };')();
const createMhs = require(path.join(web, 'mhs-hs2max.js'));
const wasm = new WebAssembly.Module(fs.readFileSync(path.join(web, 'mhs-hs2max.wasm')));
const { Engine } = require(path.join(web, 'player.js'));
const SR = 48000;
// Examples that make no sound, with the objects the player lacks.
const QUIET = { seq: [], NoiseGate: ['adc~'], Sequencer: ['noteout'] };
const lite = path.join(__dirname, '../../examples/lite');
for (const f of fs.readdirSync(lite).filter((n) => n.endsWith('.hs'))) {
  EXAMPLES[f.slice(0, -3)] = fs.readFileSync(path.join(lite, f), 'utf8').replace(/^module \w+ where/m, 'module Patch where');
}

// Play a patch for a second: how far each channel moves from its mean.
function play(doc) {
  const e = new Engine(doc, SR), l = new Float32Array(SR), r = new Float32Array(SR);
  for (let i = 0; i < SR; i += 128) e.process(l.subarray(i, i + 128), r.subarray(i, i + 128), Math.min(128, SR - i));
  const swing = [l, r].map((c) => { const m = c.reduce((a, v) => a + v, 0) / SR; return c.reduce((a, v) => Math.max(a, Math.abs(v - m)), 0); });
  return { swing, unsupported: [...e.unsupported], notes: e.report().notes };
}

const BAD = [
  'Cannot connect metro outlet 0 (Bang) to cycle~ inlet 0: it rejects Bang',
  'dac~ has no inlet 2 (it has 2)',
  'metro has no outlet 1 (it has 1)',
];

(async () => {
  let failed = 0;
  for (const [name, code] of Object.entries(EXAMPLES)) {
    const out = [], err = [];
    const keep = (xs) => (s) => { if (!/cannot find config file/.test(s)) xs.push(s.replace(/\x1b\[[0-9;]*m/g, '')); };
    const m = await createMhs({
      print: keep(out), printErr: keep(err),
      instantiateWasm: (imports, ok) => { WebAssembly.instantiate(wasm, imports).then((i) => ok(i, wasm)); return {}; },
    });
    m.FS.mkdirTree('/work');
    m.FS.chdir('/work');
    m.FS.writeFile('Patch.hs', code);
    m.FS.writeFile('Main.hs', MAIN);
    let rc;
    try { rc = m.callMain(['-r', 'Main.hs']); } catch (e) { rc = e.status === undefined ? String(e) : e.status; }
    let boxes = 0, sound = 'not played', played = false;
    try {
      const doc = JSON.parse(m.FS.readFile('patch.maxpat', { encoding: 'utf8' }));
      boxes = doc.patcher.boxes.length;
      const p = play(doc), quiet = QUIET[name];
      sound = `swings ${p.swing.map((v) => v.toFixed(2)).join(' ')}`;
      if (p.unsupported.length) sound += `, without ${p.unsupported.join(' ')}`;
      played = p.notes.length === 0 && String(p.unsupported) === String(quiet || []) && p.swing.every((v) => (quiet ? v === 0 : v > 0.05));
    } catch (e) { if (name !== 'bad') err.push(String(e)); }
    const ok = name === 'bad'
      ? rc === 1 && JSON.stringify(out) === JSON.stringify(BAD)
      : rc === 0 && boxes > 0 && err.length === 0 && played;
    console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}: exit ${rc}, ${boxes} boxes, ${sound}`);
    if (!ok) { failed++; for (const l of [...err, ...out]) console.log('     ' + l); }
  }
  process.exit(failed ? 1 : 0);
})();
