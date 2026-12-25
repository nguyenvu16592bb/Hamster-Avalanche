// Hamster Tuyết — haptics test: stub navigator.vibrate, play for real, and
// prove buzz() reaches it on launch / POW-combo / STOP, and that turning
// Rung off in Settings (hs_vibrate) stops it. Target: the 1-file build.
// Overrides: HAMSTER_URL=... SHOTS_DIR=...
import { chromium } from '/home/hatch/workspace/proactivity/squad-ghost-1file-20261221/node_modules/playwright-core/index.mjs';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const URL_ = process.env.HAMSTER_URL || ('file://' + path.join(ROOT, 'hamster-tuyet-1file.html'));
const SHOTS = process.env.SHOTS_DIR ? path.resolve(process.env.SHOTS_DIR) : path.join(ROOT, 'shots');
const EXE = process.env.HOME + '/.cache/ms-playwright/chromium_headless_shell-1259/chrome-headless-shell-linux64/chrome-headless-shell';
fs.mkdirSync(SHOTS, { recursive: true });

const S = 390 / 720, OY = (844 - 1280 * S) / 2;
const X = dx => dx * S, Y = dy => OY + dy * S;
let pass = 0, fail = 0;
const check = (name, ok, detail = '') => {
  if (ok) pass++; else fail++;
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${detail ? '  — ' + detail : ''}`);
};
const sleep = ms => new Promise(r => setTimeout(r, ms));

const browser = await chromium.launch({ executablePath: EXE, args: ['--enable-unsafe-swiftshader', '--no-sandbox'] });
const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true, deviceScaleFactor: 1 });
const page = await ctx.newPage();
const pageErrors = [];
page.on('pageerror', e => { pageErrors.push(e.message); console.log('  [pageerror]', e.message); });
await page.addInitScript(() => {
  window.__vib = [];
  Object.defineProperty(navigator, 'vibrate', {
    configurable: true,
    value: p => { window.__vib.push(Array.isArray(p) ? [...p] : [p]); return true; },
  });
});

async function save() {
  try {
    const raw = await page.evaluate(() => localStorage.getItem('hamster-tuyet/save'));
    const o = {};
    if (raw) for (const line of raw.split('\n')) {
      const m = line.match(/^\s*([\w]+)\s*=\s*(.+?)\s*$/);
      if (m) o[m[1]] = m[2];
    }
    return o;
  } catch { return {}; }
}
const num = (o, k, d = 0) => (o[k] === undefined ? d : Number(o[k]));
async function waitState(st, timeout = 60000) {
  const t0 = Date.now();
  while (Date.now() - t0 < timeout) {
    const sv = await save();
    if (num(sv, 'hs_dbg_state', -1) === st) return sv;
    await sleep(250);
  }
  return await save();
}
const vib = () => page.evaluate(() => window.__vib);
const buzzCalls = () => page.evaluate(() => window.__hsBuzzCalls || []);
const hasPattern = (list, pat) => list.some(p => JSON.stringify(p) === JSON.stringify(pat));
async function clickDesign(dx, dy) {
  await page.mouse.move(X(dx), Y(dy));
  await page.mouse.down(); await sleep(25); await page.mouse.up();
  await sleep(350);
}
async function launch() {
  await page.mouse.move(X(360), Y(780));
  await page.mouse.down(); await sleep(150);
  for (let i = 1; i <= 10; i++) { await page.mouse.move(X(360), Y(780) + 18.5 * i); await sleep(45); }
  await sleep(300);
  await page.mouse.up();
}

console.log('TARGET', URL_);
await page.goto(URL_).catch(e => console.log('  goto error', e.message));
let sv = await waitState(1, 20000);
check('boot -> home', num(sv, 'hs_dbg_state', -1) === 1, `state=${sv.hs_dbg_state} hs_vibrate=${sv.hs_vibrate}`);
await sleep(600);
await page.screenshot({ path: path.join(SHOTS, 'vib-home.png') }).catch(() => {});

// run 1: vibrate ON (default)
await clickDesign(360, 1010); // CHƠI
sv = await waitState(2, 20000);
await launch();
sv = await waitState(3, 20000);
await sleep(500);
let v = await vib(); let b = await buzzCalls();
check('launch vibrates [25] (Rung on)', hasPattern(v, [25]) && b.some(c => c.kind === 'launch' && c.on),
  `vib=${JSON.stringify(v)} buzz=${JSON.stringify(b)}`);

sv = await waitState(4, 90000); // coin rush
const smashed = num(sv, 'hs_dbg_smashed');
v = await vib(); b = await buzzCalls();
if (smashed > 0) {
  check('POW/combo vibrates during roll', hasPattern(v, [35]) || hasPattern(v, [30, 40, 70]),
    `smashed=${smashed} vib=${JSON.stringify(v)}`);
} else {
  check('POW/combo vibrates during roll', false, `inconclusive: smashed=0 this run, vib=${JSON.stringify(v)}`);
}
await clickDesign(360, 880); // STOP
sv = await waitState(5, 30000);
await sleep(400);
v = await vib(); b = await buzzCalls();
check('STOP vibrates [70,50,70]', hasPattern(v, [70, 50, 70]) && b.some(c => c.kind === 'stop' && c.on),
  `state=${sv.hs_dbg_state} vib=${JSON.stringify(v)}`);

// turn Rung OFF in settings, launch again: no new vibration
await clickDesign(360, 930); // Trang chủ
sv = await waitState(1, 20000);
await clickDesign(650, 185); // settings gear
sv = await waitState(10, 20000);
await sleep(500);
await page.screenshot({ path: path.join(SHOTS, 'vib-settings-on.png') }).catch(() => {});
await clickDesign(360, 556); // Rung toggle (GFX settings layout)
await sleep(600);
sv = await save();
await page.screenshot({ path: path.join(SHOTS, 'vib-settings-off.png') }).catch(() => {});
check('settings Rung toggle saves hs_vibrate off', String(sv.hs_vibrate) === 'false' || String(sv.hs_vibrate) === '0',
  `hs_vibrate=${sv.hs_vibrate}`);
await clickDesign(360, 1085); // back (top edge of back button)
sv = await waitState(1, 20000);
const vibBefore = (await vib()).length;
await clickDesign(360, 1010);
sv = await waitState(2, 20000);
await launch();
sv = await waitState(3, 20000);
await sleep(600);
v = await vib(); b = await buzzCalls();
const lastLaunch = [...b].reverse().find(c => c.kind === 'launch');
check('launch does NOT vibrate when Rung off', v.length === vibBefore && lastLaunch && lastLaunch.on === false,
  `vib ${vibBefore}->${v.length} lastLaunch=${JSON.stringify(lastLaunch)}`);

check('pageerror count = 0', pageErrors.length === 0, `${pageErrors.length} pageerror(s)`);
console.log(`TOTAL ${pass} PASS / ${fail} FAIL (${pass + fail} checks)`);
await browser.close();
process.exit(fail ? 1 : 0);
