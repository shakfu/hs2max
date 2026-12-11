// Run every example of index.html through the built browser compiler.
// Usage: node lite/web/check.cjs build/web   (make test-web)
// "bad" must fail with its three errors; the others must build.
const fs = require('fs'), path = require('path');
const web = path.resolve(process.argv[2] || 'build/web');
const html = fs.readFileSync(path.join(web, 'index.html'), 'utf8');
const src = html.slice(html.indexOf('const EXAMPLES = {'), html.indexOf('\n{\nconst $ ='));
const { EXAMPLES, MAIN } = new Function(src + '; return { EXAMPLES, MAIN };')();
const createMhs = require(path.join(web, 'mhs-hs2max.js'));
const wasm = new WebAssembly.Module(fs.readFileSync(path.join(web, 'mhs-hs2max.wasm')));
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
    let boxes = 0;
    try { boxes = JSON.parse(m.FS.readFile('patch.maxpat', { encoding: 'utf8' })).patcher.boxes.length; } catch (e) {}
    const ok = name === 'bad'
      ? rc === 1 && JSON.stringify(out) === JSON.stringify(BAD)
      : rc === 0 && boxes > 0 && err.length === 0;
    console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}: exit ${rc}, ${boxes} boxes`);
    if (!ok) { failed++; for (const l of [...err, ...out]) console.log('     ' + l); }
  }
  process.exit(failed ? 1 : 0);
})();
