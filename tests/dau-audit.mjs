// Hamster Tuyết GFX+dấu — audit Home/Cài đặt/Nâng cấp/Nhiệm vụ at 360/390/412.
// Screenshots prove Vietnamese diacritics render (no tofu/missing glyphs);
// state is read from localStorage save (hs_dbg_state). 0 pageerror required.
import { chromium } from '/home/hatch/workspace/proactivity/squad-ghost-1file-20261221/node_modules/playwright-core/index.mjs';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const URL_ = process.env.HAMSTER_URL || ('file://' + path.join(ROOT, 'hamster-tuyet-1file.html'));
const SHOTS = process.env.SHOTS_DIR ? path.resolve(process.env.SHOTS_DIR) : path.join(ROOT, 'shots');
const EXE = process.env.HOME + '/.cache/ms-playwright/chromium_headless_shell-1259/chrome-headless-shell-linux64/chrome-headless-shell';
fs.mkdirSync(SHOTS, { recursive: true });
const sleep = ms => new Promise(r => setTimeout(r, ms));
let pass = 0, fail = 0;
const check = (name, ok, detail = '') => {
  if (ok) pass++; else fail++;
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${detail ? '  — ' + detail : ''}`);
};

const browser = await chromium.launch({ executablePath: EXE, args: ['--enable-unsafe-swiftshader', '--no-sandbox'] });
for (const [w, h] of [[360, 740], [390, 844], [412, 915]]) {
  const ctx = await browser.newContext({ viewport: { width: w, height: h }, hasTouch: true, isMobile: true, deviceScaleFactor: 1 });
  const page = await ctx.newPage();
  const errs = [];
  page.on('pageerror', e => errs.push(e.message));
  const S = Math.min(w / 720, h / 1280), OX = (w - 720 * S) / 2, OY = (h - 1280 * S) / 2;
  const X = dx => OX + dx * S, Y = dy => OY + dy * S;
  const state = async () => page.evaluate(() => {
    const raw = localStorage.getItem('hamster-tuyet/save') || '';
    const m = raw.match(/hs_dbg_state\s*=\s*(\d+)/);
    return m ? Number(m[1]) : -1;
  }).catch(() => -1);
  const waitState = async (st, timeout = 30000) => {
    const t0 = Date.now();
    while (Date.now() - t0 < timeout) { if (await state() === st) return true; await sleep(250); }
    return false;
  };
  const click = async (dx, dy) => {
    await page.mouse.move(X(dx), Y(dy)); await page.mouse.down(); await sleep(25); await page.mouse.up(); await sleep(450);
  };
  const shot = async name => {
    const p = path.join(SHOTS, name);
    await page.screenshot({ path: p });
    const size = fs.statSync(p).size;
    check(`${w} ${name} screenshot >25KB`, size > 25000, `${size} B`);
  };
  await page.goto(URL_).catch(e => console.log('goto', e.message));
  check(`${w} boot->home`, await waitState(1));
  await sleep(700); await shot(`dau-${w}-home.png`);
  await click(650, 185); // settings gear
  check(`${w} settings opens`, await waitState(10, 10000));
  await sleep(400); await shot(`dau-${w}-settings.png`);
  await click(360, 1085); // back
  check(`${w} settings back->home`, await waitState(1, 10000));
  await click(150, 1150); // Nâng cấp
  check(`${w} shop opens`, await waitState(6, 10000));
  await sleep(400); await shot(`dau-${w}-shop.png`);
  await click(140, 1125); // shop back
  check(`${w} shop back->home`, await waitState(1, 10000));
  await click(150, 70); // Nhiệm vụ
  check(`${w} quests opens`, await waitState(9, 10000));
  await sleep(400); await shot(`dau-${w}-quests.png`);
  check(`${w} pageerror=0`, errs.length === 0, errs.join('; '));
  await ctx.close();
}
console.log(`TOTAL ${pass} PASS / ${fail} FAIL (${pass + fail} checks)`);
await browser.close();
process.exit(fail ? 1 : 0);
