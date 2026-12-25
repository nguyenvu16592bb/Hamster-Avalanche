// FPS + screenshot probe (headless SwiftShader — NOT a real phone).
// Usage: HAMSTER_URL=file://... SHOTS_DIR=... TAG=before node tests/fps-probe.mjs
import { chromium } from '/home/hatch/workspace/proactivity/squad-ghost-1file-20261221/node_modules/playwright-core/index.mjs';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const URL_ = process.env.HAMSTER_URL || ('file://' + path.join(ROOT, 'hamster-tuyet-1file.html'));
const SHOTS = process.env.SHOTS_DIR ? path.resolve(process.env.SHOTS_DIR) : path.join(ROOT, 'shots');
const TAG = process.env.TAG || 'probe';
const W = Number(process.env.VW || 390), H = Number(process.env.VH || 844);
const EXE = process.env.HOME + '/.cache/ms-playwright/chromium_headless_shell-1259/chrome-headless-shell-linux64/chrome-headless-shell';
fs.mkdirSync(SHOTS, { recursive: true });
const S = W / 720, OY = (H - 1280 * S) / 2;
const X = dx => dx * S, Y = dy => OY + dy * S;
const sleep = ms => new Promise(r => setTimeout(r, ms));
const browser = await chromium.launch({ executablePath: EXE, args: ['--enable-unsafe-swiftshader', '--no-sandbox'] });
const ctx = await browser.newContext({ viewport: { width: W, height: H }, hasTouch: true, isMobile: true, deviceScaleFactor: 1 });
const page = await ctx.newPage();
const errors = [];
page.on('pageerror', e => errors.push(e.message));
async function save() {
  const raw = await page.evaluate(() => localStorage.getItem('hamster-tuyet/save')).catch(() => null);
  const o = {};
  if (raw) for (const line of raw.split('\n')) { const m = line.match(/^\s*([\w]+)\s*=\s*(.+?)\s*$/); if (m) o[m[1]] = m[2]; }
  return o;
}
async function waitState(st, timeout = 25000) {
  const t0 = Date.now();
  while (Date.now() - t0 < timeout) { const o = await save(); if (Number(o.hs_dbg_state) === st) return o; await sleep(250); }
  return await save();
}
async function fps(ms) {
  return await page.evaluate(dur => new Promise(res => {
    let frames = 0; const t0 = performance.now();
    const tick = () => { frames++; if (performance.now() - t0 < dur) requestAnimationFrame(tick); else res(Math.round(frames / ((performance.now() - t0) / 1000) * 10) / 10); };
    requestAnimationFrame(tick);
  }), ms);
}
console.log('TARGET', URL_, W + 'x' + H);
await page.goto(URL_);
let sv = await waitState(1);
console.log('state', sv.hs_dbg_state, 'quality', sv.hs_quality, 'fx', sv.hs_fx);
await sleep(800);
await page.screenshot({ path: path.join(SHOTS, `${TAG}-home-${W}.png`) });
console.log('FPS_HOME', await fps(3000));
// PLAY -> sling -> launch
await page.mouse.move(X(360), Y(1010)); await page.mouse.down(); await sleep(25); await page.mouse.up();
sv = await waitState(2); console.log('sling state', sv.hs_dbg_state);
await sleep(500);
await page.mouse.move(X(360), Y(780)); await page.mouse.down(); await sleep(150);
for (let i = 1; i <= 10; i++) { await page.mouse.move(X(360), Y(780) + 18.5 * i * (W / 390)); await sleep(45); }
await sleep(300); await page.mouse.up();
sv = await waitState(3); console.log('roll state', sv.hs_dbg_state);
await sleep(1200);
await page.screenshot({ path: path.join(SHOTS, `${TAG}-roll-${W}.png`) });
const fpsRoll = await fps(4000);
sv = await save();
console.log('FPS_ROLL', fpsRoll, 'dist', sv.hs_dbg_dist, 'state', sv.hs_dbg_state);
await page.screenshot({ path: path.join(SHOTS, `${TAG}-roll2-${W}.png`) });
console.log('PAGEERRORS', errors.length, errors.join(' | '));
await browser.close();
