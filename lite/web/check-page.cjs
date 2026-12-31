// Load the built playground in headless Chrome, play a patch, and use its boxes.
// Usage: node lite/web/check-page.cjs build/web   (make test-page)
// check.cjs runs the compiler and the player without the page; this runs the page's script.
// Set CHROME to choose the browser. Chrome is driven over its debugging pipe, so no package is needed.
const fs = require('fs'), path = require('path'), os = require('os'), http = require('http');
const { spawn } = require('child_process');
const web = path.resolve(process.argv[2] || 'build/web');
const LIMIT = 60000;

function findChrome() {
  if (process.env.CHROME) return process.env.CHROME;
  const names = ['google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser'];
  const found = (process.env.PATH || '').split(path.delimiter).flatMap((d) => names.map((n) => path.join(d, n)));
  found.push('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '/Applications/Chromium.app/Contents/MacOS/Chromium');
  for (const cache of [path.join(os.homedir(), 'Library/Caches/ms-playwright'), path.join(os.homedir(), '.cache/ms-playwright')]) {
    if (!fs.existsSync(cache)) continue;
    for (const v of fs.readdirSync(cache).filter((n) => n.startsWith('chromium_headless_shell-')).sort().reverse()) {
      for (const d of fs.readdirSync(path.join(cache, v))) found.push(path.join(cache, v, d, 'chrome-headless-shell'), path.join(cache, v, d, 'headless_shell'));
    }
  }
  return found.find((f) => fs.existsSync(f));
}

// The metro repaints a button and a number box every 40 ms, less than a press lasts.
const PATCH = `module Patch where

import Hs2Max.Lite
import qualified Hs2Max.Lite.Objects as O

patch :: Patch s ()
patch = do
  tick <- O.toggle [] >- O.metro [40]
  b <- O.button []
  tick ~> b
  count <- O.counter []
  b ~> count
  n <- O.number [("maximum", 5000)]
  count ~> n
  pn <- O.print ["n"]
  n ~> pn
  s <- O.slider [("size", 1000)]
  ps <- O.print ["s"]
  s ~> ps
`;

const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.woff2': 'font/woff2' };
const server = http.createServer((req, res) => {
  const file = path.join(web, path.normalize(decodeURIComponent(req.url.split('?')[0])).replace(/\/$/, '/index.html'));
  fs.readFile(file, (err, data) => { res.writeHead(err ? 404 : 200, { 'content-type': TYPES[path.extname(file)] || 'application/octet-stream' }); res.end(err ? '' : data); });
});
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

(async () => {
  const chrome = findChrome();
  if (!chrome) { console.log('FAIL page: no Chrome or Chromium found; set CHROME to its path'); process.exit(1); }
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'hs2max-page-'));
  const child = spawn(chrome, ['--headless', '--remote-debugging-pipe', '--disable-audio-output', '--autoplay-policy=no-user-gesture-required', '--no-first-run', '--window-size=1400,900', `--user-data-dir=${profile}`, 'about:blank'], { stdio: ['ignore', 'ignore', 'ignore', 'pipe', 'pipe'] });
  let failed = 0, passed = 0, finished = false;
  const finish = (why) => {
    if (finished) return;
    finished = true;
    if (why) { failed++; console.log(`FAIL page: ${why}`); }
    console.log(`${passed} page checks passed, ${failed} failed`);
    const quit = () => { try { fs.rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 100 }); } catch (e) {} process.exit(failed ? 1 : 0); };
    if (child.exitCode !== null || !child.pid) return quit();
    child.once('exit', quit); child.kill('SIGKILL');
  };
  const same = (name, got, want) => { if (JSON.stringify(got) === JSON.stringify(want)) passed++; else { failed++; console.log(`FAIL ${name}\n     got  ${JSON.stringify(got)}\n     want ${JSON.stringify(want)}`); } };
  setTimeout(() => finish(`not finished after ${LIMIT / 1000} s`), LIMIT);
  child.on('error', (e) => finish(`${chrome}: ${e.message}`));
  child.on('exit', () => finish('Chrome exited'));

  // Messages on the pipe end in a NUL.
  const waiting = new Map(), errors = [];
  let id = 0, session, text = '';
  child.stdio[3].on('error', () => {});
  child.stdio[4].setEncoding('utf8').on('data', (d) => {
    const parts = (text + d).split('\0');
    text = parts.pop();
    for (const m of parts.map((p) => JSON.parse(p))) {
      if (m.id) { const [ok, no] = waiting.get(m.id); waiting.delete(m.id); if (m.error) no(new Error(m.error.message)); else ok(m.result); }
      else if (m.method === 'Runtime.exceptionThrown') { const x = m.params.exceptionDetails; errors.push((x.exception && x.exception.description) || x.text); }
    }
  });
  const cmd = (method, params = {}) => new Promise((ok, no) => { waiting.set(++id, [ok, no]); child.stdio[3].write(JSON.stringify({ id, method, params, sessionId: session }) + '\0'); });
  const js = async (expression) => {
    const r = await cmd('Runtime.evaluate', { expression, returnByValue: true, awaitPromise: true });
    if (r.exceptionDetails) throw new Error(`${expression}: ${r.exceptionDetails.exception.description}`);
    return r.result.value;
  };
  const until = async (what, expression, ms = 20000) => {
    for (const end = Date.now() + ms; Date.now() < end; await sleep(25)) {
      if (errors.length) throw new Error(`the page threw ${errors[0]}`);
      if (await js(expression)) return;
    }
    throw new Error(`waited ${ms / 1000} s for ${what}; the page says: ${await js("document.getElementById('log').innerText")}`);
  };

  try {
    const { targetId } = await cmd('Target.createTarget', { url: 'about:blank' });
    session = (await cmd('Target.attachToTarget', { targetId, flatten: true })).sessionId;
    await cmd('Runtime.enable');
    await cmd('Page.navigate', { url: `http://127.0.0.1:${server.address().port}/` });
    const built = "!!document.getElementById('build') && !document.getElementById('build').disabled && !!document.querySelector('.fig svg g')";
    await until('the first example', built);
    await js(`ace.edit('editor').setValue(${JSON.stringify(PATCH)}, -1); document.querySelector('.fig svg').innerHTML = ''; document.getElementById('build').click()`);
    await until('the test patch', built);
    await js("document.getElementById('play').click()");
    // The console grows to its full height as lines print, and the drawing shrinks to make room.
    await until('the metro to run', "(() => { const c = document.getElementById('console'); return c.scrollHeight > c.clientHeight + 20; })()");

    const at = async (cls) => js(`(() => { const g = [...document.querySelectorAll('.live')].find((g) => g.getAttribute('aria-label') === '${cls}'), r = g.getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2, r.height]; })()`);
    const press = async (x, y, hold) => {
      await cmd('Input.dispatchMouseEvent', { type: 'mousePressed', x, y, button: 'left', buttons: 1, clickCount: 1 });
      await sleep(hold);
      await cmd('Input.dispatchMouseEvent', { type: 'mouseReleased', x, y, button: 'left', clickCount: 1 });
    };
    // Measure at each press: the drawing moves when the panel below it changes.
    const pressBox = async (cls, hold = 5) => { const [x, y] = await at(cls); await press(x, y, hold); };
    const key = async (k, more = {}) => { await cmd('Input.dispatchKeyEvent', { type: 'keyDown', key: k, code: k, ...more }); await cmd('Input.dispatchKeyEvent', { type: 'keyUp', key: k, code: k }); };
    const type = async (s) => { for (const c of s) await key(c, { text: c }); };
    const printed = (tag) => js(`document.getElementById('console').textContent.split('\\n').filter((l) => l.startsWith('${tag}: ')).map((l) => +l.slice(3))`);
    const field = "!!document.getElementById('value')";

    const notes = await js("[...document.querySelectorAll('#notes li')].map((l) => l.textContent)");
    same('the page names what was not compared with Max', [notes.length, /^Not compared with Max: .*metro/.test(notes[0]), /^metro: /.test(notes[1])], [2, true, true]);

    // Boxes that repaint during the press
    await js("window.clicks = 0; document.querySelector('.fig svg').addEventListener('click', (e) => { if (e.target.closest('.live')) window.clicks++; })");
    for (let k = 0; k < 5; k++) await pressBox('button', 90);
    same('a button that is updating takes every click', await js('window.clicks'), 5);
    let opened = 0;
    for (let k = 0; k < 5; k++) { await pressBox('number', 90); if (await js(field)) opened++; await key('Escape'); }
    same('a number box that is updating opens on every click', opened, 5);

    // The toggle stops the metro; then only typing changes the number.
    await pressBox('toggle');
    let last = -1;
    for (let k = 0; k < 20 && last !== (last = (await printed('n')).length); k++) await sleep(200);
    const before = (await printed('n')).at(-1), typed = async () => { await sleep(150); return (await printed('n')).slice((await printed('n')).lastIndexOf(before)); };
    await pressBox('number'); await type('2000');
    same('typing sends nothing yet', await typed(), [before]);
    await key('Enter');
    same('Enter sends the number and closes the field', [await typed(), await js(field)], [[before, 2000], false]);
    await pressBox('number'); await type('77'); await key('Escape');
    same('Escape discards the number', [await typed(), await js(field)], [[before, 2000], false]);
    await pressBox('number'); await type('123'); await press(1000, 20, 5);
    same('a click outside sends the number', [await typed(), await js(field)], [[before, 2000, 123], false]);

    const [sx, sy, sh] = await at('slider');
    await press(sx, sy - sh / 2 + 3, 5);
    await until('the slider', "document.getElementById('console').textContent.includes('s: ')");
    const top = (await printed('s')).at(-1);
    same('a slider reaches the top of its size', top > 900 && top <= 999, true);

    await js("document.getElementById('play').click()");
    same('Stop', await js("document.getElementById('play').textContent"), 'Play');
    same('the page throws no error', errors, []);
    finish();
  } catch (e) { finish(e.message); }
})();
