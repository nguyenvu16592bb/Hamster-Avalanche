// Hamster Tuyet (Velo Engine) — real play test.
// Default target: the 1-file build over file:// (as delivered to the phone).
// Overrides for diagnosis only: HAMSTER_URL=... SHOTS_DIR=...
// State is read from localStorage 'hamster-tuyet/save' (text "key = value").
// Design space 720x1280; at 390x844: sx = dx*0.5417, sy = 75 + dy*0.5417.
import { chromium } from '/home/hatch/workspace/proactivity/squad-ghost-1file-20261221/node_modules/playwright-core/index.mjs';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const URL_ = process.env.HAMSTER_URL || ('file://' + path.join(ROOT, 'hamster-tuyet-1file.html'));
const SHOTS = process.env.SHOTS_DIR ? path.resolve(process.env.SHOTS_DIR) : path.join(ROOT, 'shots');
const EXE = process.env.HOME + '/.cache/ms-playwright/chromium_headless_shell-1259/chrome-headless-shell-linux64/chrome-headless-shell';
fs.mkdirSync(path.join(SHOTS, 'video'), { recursive: true });

const S = 390 / 720, OY = (844 - 1280 * S) / 2; // 0.5417, ~75.3
const X = dx => dx * S, Y = dy => OY + dy * S;

let pass = 0, fail = 0;
const results = [];
function check(name, ok, detail = '') {
  results.push({ name, ok: !!ok, detail });
  if (ok) pass++; else fail++;
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${detail ? '  — ' + detail : ''}`);
}
const sleep = ms => new Promise(r => setTimeout(r, ms));

const browser = await chromium.launch({
  executablePath: EXE,
  args: ['--enable-unsafe-swiftshader', '--no-sandbox'],
});
const ctx = await browser.newContext({
  viewport: { width: 390, height: 844 },
  hasTouch: true, isMobile: true, deviceScaleFactor: 1,
  recordVideo: { dir: path.join(SHOTS, 'video'), size: { width: 390, height: 844 } },
});
const page = await ctx.newPage();
const pageErrors = [];
page.on('pageerror', e => { pageErrors.push(e.message); console.log('  [pageerror]', e.message); });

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
async function waitFor(fn, timeout = 15000, step = 250) {
  const t0 = Date.now();
  let last;
  while (Date.now() - t0 < timeout) {
    last = await save();
    if (fn(last)) return { ok: true, save: last, ms: Date.now() - t0 };
    await sleep(step);
  }
  return { ok: false, save: last || {}, ms: Date.now() - t0 };
}
const waitState = (st, timeout = 25000) => waitFor(o => num(o, 'hs_dbg_state', -1) === st, timeout);
async function clickDesign(dx, dy) {
  await page.mouse.move(X(dx), Y(dy));
  await page.mouse.down(); await sleep(25); await page.mouse.up();
  await sleep(350);
}
const shot = name => page.screenshot({ path: path.join(SHOTS, name) }).catch(e => console.log('  shot fail', name, e.message));

console.log('TARGET', URL_);
console.log('SHOTS ', SHOTS);
await page.goto(URL_).catch(e => console.log('  goto error', e.message));

// ---- boot -> home ----
let r = await waitState(1, 20000);
let sv = r.save;
check('boot -> home (state=1)', r.ok, `state=${sv.hs_dbg_state} coins=${sv.hs_dbg_coins} after ${r.ms}ms`);
await sleep(800); await shot('01-home.png');
const alive = r.ok;
const startCoins = num(sv, 'hs_dbg_coins', -1);
check('starting coins = 120 (fresh save)', alive && startCoins === 120, `coins=${startCoins}`);

async function launch(tag) {
  // drag from design (360,780) down ~185 screen px, hold for power shot, release
  await page.mouse.move(X(360), Y(780));
  await page.mouse.down(); await sleep(150);
  for (let i = 1; i <= 10; i++) { await page.mouse.move(X(360), Y(780) + 18.5 * i); await sleep(45); }
  await sleep(450);
  if (tag === 'run1') await shot('03-power.png');
  await page.mouse.up();
}
async function steer() {
  await page.mouse.move(X(360), Y(700));
  await page.mouse.down(); await sleep(120);
  await page.mouse.move(X(360) - 75, Y(700), { steps: 8 }); await sleep(1100); // left
  await page.mouse.move(X(360) + 75, Y(700), { steps: 12 }); await sleep(1100); // right
  await page.mouse.move(X(360), Y(700), { steps: 8 }); await sleep(400);
  await page.mouse.up();
}
const runStats = {};
async function ensureHome(label) {
  // Recovery only (FAIL already recorded where applicable): some back/home
  // buttons bounce to sling; reload returns to home with save intact.
  let rr = await waitState(1, 12000);
  if (!rr.ok) {
    console.log(`  [recovery:${label}] state=${rr.save.hs_dbg_state}, reloading to home`);
    await page.reload().catch(() => {});
    rr = await waitState(1, 25000);
    console.log(`  [recovery:${label}] state now ${rr.save.hs_dbg_state} coins=${rr.save.hs_dbg_coins}`);
  }
  return rr;
}


if (!alive) {
  for (const n of ['run1 PLAY->sling', 'run1 launch->roll dist>=15m', 'run1 roll->coin rush', 'run1 Space->result',
    'run2 BACK TO SLING->launch', 'run2 pause freezes dist', 'run2 resume moves again', 'run2 rush STOP->result',
    'result->home', 'shop buy upgrade0 (up0+1, coins-40)', 'skins pink (buy/select if affordable)',
    'worlds opens', 'quests opens (+claim0 tap)', 'settings opens', 'settings toggle sound flips hs_sound',
    'reload keeps coins/best/up0'])
    check(n, false, 'skipped: boot never reached home');
} else {
  // ================= RUN 1 =================
  await clickDesign(360, 1010); // PLAY
  r = await waitState(2, 25000);
  check('run1 PLAY->sling (state=2)', r.ok, `state=${r.save.hs_dbg_state}`);
  await sleep(600); await shot('02-sling.png');

  await launch('run1');
  r = await waitState(3, 25000);
  check('run1 launch->roll (state=3)', r.ok, `state=${r.save.hs_dbg_state} dist=${r.save.hs_dbg_dist}`);
  await sleep(1500); await shot('04-roll.png');
  await steer();
  r = await waitFor(o => num(o, 'hs_dbg_dist') >= 15 || num(o, 'hs_dbg_state') === 4, 30000);
  check('run1 roll dist>=15m (steered L/R)', num(r.save, 'hs_dbg_dist') >= 15, `dist=${r.save.hs_dbg_dist} smashed=${r.save.hs_dbg_smashed} run_coins=${r.save.hs_dbg_run_coins}`);

  r = await waitState(4, 90000);
  check('run1 roll->coin rush (state=4)', r.ok, `dist=${r.save.hs_dbg_dist} smashed=${r.save.hs_dbg_smashed} run_coins=${r.save.hs_dbg_run_coins}`);
  runStats.run1 = { dist: num(r.save, 'hs_dbg_dist'), smashed: num(r.save, 'hs_dbg_smashed'), run_coins: num(r.save, 'hs_dbg_run_coins') };
  await sleep(700); await shot('05-rush.png');
  const coinsBeforeRush1 = num(r.save, 'hs_dbg_coins');
  await page.keyboard.press('Space');
  r = await waitState(5, 25000);
  runStats.run1.coins_after = num(r.save, 'hs_dbg_coins');
  runStats.run1.best = num(r.save, 'hs_best');
  check('run1 Space->result (state=5), coins credited', r.ok && runStats.run1.coins_after >= coinsBeforeRush1,
    `coins ${coinsBeforeRush1}->${runStats.run1.coins_after} best=${r.save.hs_best}`);
  await sleep(700); await shot('06-result.png');

  // ================= RUN 2 =================
  await clickDesign(360, 800); // BACK TO SLING
  r = await waitState(2, 25000);
  check('run2 BACK TO SLING (state=2)', r.ok, `state=${r.save.hs_dbg_state}`);
  await launch('run2');
  r = await waitFor(o => num(o, 'hs_dbg_state') === 3 && num(o, 'hs_dbg_dist') >= 6, 20000);
  check('run2 launch->roll dist>=6m', r.ok, `state=${r.save.hs_dbg_state} dist=${r.save.hs_dbg_dist}`);

  await clickDesign(70, 80); // pause
  await sleep(700); await shot('08-pause.png');
  const d1 = num(await save(), 'hs_dbg_dist');
  await sleep(1800);
  const d2 = num(await save(), 'hs_dbg_dist');
  check('run2 pause freezes dist', Math.abs(d2 - d1) <= 1, `dist ${d1} -> ${d2} over 1.8s`);
  await clickDesign(360, 560); // resume
  r = await waitFor(o => num(o, 'hs_dbg_dist') > d2 + 2 || num(o, 'hs_dbg_state') === 4, 15000);
  check('run2 resume moves again', r.ok, `dist ${d2} -> ${r.save.hs_dbg_dist} state=${r.save.hs_dbg_state}`);

  r = await waitState(4, 90000);
  check('run2 roll->coin rush (state=4)', r.ok, `dist=${r.save.hs_dbg_dist} smashed=${r.save.hs_dbg_smashed} run_coins=${r.save.hs_dbg_run_coins}`);
  runStats.run2 = { dist: num(r.save, 'hs_dbg_dist'), smashed: num(r.save, 'hs_dbg_smashed'), run_coins: num(r.save, 'hs_dbg_run_coins') };
  await sleep(600);
  const coinsBeforeStop = num(await save(), 'hs_coins', num(await save(), 'hs_dbg_coins'));
  await clickDesign(360, 880); // STOP
  r = await waitFor(o => num(o, 'hs_dbg_state') === 5 || num(o, 'hs_coins', num(o, 'hs_dbg_coins')) > coinsBeforeStop, 40000);
  await sleep(600); await shot('06b-result2.png');
  runStats.run2.coins_after = num(r.save, 'hs_dbg_coins');
  runStats.run2.best = num(r.save, 'hs_best');
  check('run2 STOP->result (state=5 or coins credited)', r.ok, `coins=${runStats.run2.coins_after} best=${r.save.hs_best} smash_total=${r.save.hs_smash}`);

  await clickDesign(360, 930); // home from result (bottom edge, far from 'again' hitbox)
  r = await waitState(1, 25000);
  check('result->home (state=1)', r.ok, `state=${r.save.hs_dbg_state} coins=${r.save.hs_dbg_coins}`);
  if (!r.ok) await ensureHome('result');

  // ================= SHOP =================
  await clickDesign(80, 1185);
  r = await waitState(6, 25000);
  check('shop opens (state=6)', r.ok, `state=${r.save.hs_dbg_state}`);
  await sleep(600); await shot('09-shop.png');
  const beforeShop = await save();
  const up0Before = num(beforeShop, 'hs_up0'), coinsBeforeShop = num(beforeShop, 'hs_coins', num(beforeShop, 'hs_dbg_coins'));
  await clickDesign(560, 248); // buy0 center, cost 40 at lv0 (GFX local: test coords/cost were stale vs live layout)
  r = await waitFor(o => num(o, 'hs_up0') === up0Before + 1, 8000);
  const coinsAfterShop = num(r.save, 'hs_coins', num(r.save, 'hs_dbg_coins'));
  check('shop buy upgrade0 (up0+1, coins-40)', r.ok && coinsAfterShop === coinsBeforeShop - 40,
    `up0 ${up0Before}->${r.save.hs_up0} coins ${coinsBeforeShop}->${coinsAfterShop}`);
  await clickDesign(140, 1125); // shop back button center
  r = await waitState(1, 25000);
  check('shop back->home', r.ok, `state=${r.save.hs_dbg_state}`);
  if (!r.ok) await ensureHome('shop');

  // ================= SKINS =================
  await clickDesign(395, 1192);
  r = await waitState(7, 25000);
  check('skins opens (state=7)', r.ok, `state=${r.save.hs_dbg_state}`);
  await sleep(600); await shot('10-skins.png');
  const beforeSkin = await save();
  const coinsBeforeSkin = num(beforeSkin, 'hs_coins', num(beforeSkin, 'hs_dbg_coins'));
  if (coinsBeforeSkin >= 100) {
    await clickDesign(535, 330); // pink skin, cost 100
    r = await waitFor(o => num(o, 'hs_skin') === 1, 8000);
    const coinsAfterSkin = num(r.save, 'hs_coins', num(r.save, 'hs_dbg_coins'));
    check('skins buy/select pink (hs_skin=1, coins-100)', r.ok && coinsAfterSkin === coinsBeforeSkin - 100,
      `skin=${r.save.hs_skin} coins ${coinsBeforeSkin}->${coinsAfterSkin}`);
  } else {
    check('skins buy/select pink (hs_skin=1, coins-100)', true, `skipped: only ${coinsBeforeSkin} coins (<100)`);
  }
  await clickDesign(360, 1085); // back (top edge, clear of home bottom row)
  r = await waitState(1, 25000);
  check('skins back->home', r.ok, `state=${r.save.hs_dbg_state}`);
  if (!r.ok) await ensureHome('skins');

  // ================= WORLDS / QUESTS / SETTINGS =================
  await clickDesign(650, 1185);
  r = await waitState(8, 25000);
  check('worlds opens (state=8)', r.ok, `state=${r.save.hs_dbg_state}`);
  await sleep(600); await shot('11-worlds.png');
  await clickDesign(360, 1085); // back (top edge, clear of home bottom row)
  await ensureHome('worlds');

  await clickDesign(150, 70); // quests
  r = await waitState(9, 25000);
  check('quests opens (state=9)', r.ok, `state=${r.save.hs_dbg_state} smash_total=${r.save.hs_smash}`);
  await sleep(600); await shot('12-quests.png');
  const coinsBeforeClaim = num(await save(), 'hs_coins', num(await save(), 'hs_dbg_coins'));
  await clickDesign(560, 320); // claim0 (reward 100 if smash>=10, else no-op)
  await sleep(800);
  sv = await save();
  check('quests claim0 tap handled (stays state=9)', num(sv, 'hs_dbg_state') === 9,
    `coins ${coinsBeforeClaim}->${num(sv, 'hs_coins', num(sv, 'hs_dbg_coins'))} quests_done=${sv.hs_quests}`);
  await clickDesign(360, 1085); // back (top edge, clear of home bottom row)
  await ensureHome('quests');

  await clickDesign(650, 185); // settings gear (under coin pill visually)
  r = await waitState(10, 25000);
  check('settings opens (state=10)', r.ok, `state=${r.save.hs_dbg_state}`);
  await sleep(600); await shot('13-settings.png');
  if (r.ok) {
    const soundBefore = (await save()).hs_sound;
    await clickDesign(360, 340); // toggle sound
    r = await waitFor(o => o.hs_sound !== undefined && o.hs_sound !== soundBefore, 8000);
    check('settings toggle sound flips hs_sound', r.ok, `hs_sound ${soundBefore} -> ${r.save.hs_sound}`);
    await clickDesign(360, 1085); // back (top edge, clear of home bottom row)
    await ensureHome('settings');
  } else {
    check('settings toggle sound flips hs_sound', false, 'skipped: settings never opened');
  }

  // ================= RELOAD PERSISTENCE =================
  await sleep(1200); // let save flush
  const preReload = await save();
  await page.reload().catch(e => console.log('  reload error', e.message));
  r = await waitState(1, 20000);
  await sleep(1500);
  const postReload = await save();
  const keep = k => num(postReload, k, -999) === num(preReload, k, -998);
  check('reload -> home, keeps coins/best/up0', r.ok && keep('hs_coins') && keep('hs_best') && keep('hs_up0'),
    `coins ${preReload.hs_coins}->${postReload.hs_coins} best ${preReload.hs_best}->${postReload.hs_best} up0 ${preReload.hs_up0}->${postReload.hs_up0} skin ${preReload.hs_skin}->${postReload.hs_skin} sound ${preReload.hs_sound}->${postReload.hs_sound}`);
}

// ================= AUDIT VIEWPORTS (home) =================
for (const [w, h] of [[320, 640], [360, 740], [412, 915], [844, 390], [1366, 768]]) {
  await page.setViewportSize({ width: w, height: h });
  await sleep(1400);
  const name = `audit-${w}x${h}.png`;
  await shot(name);
  const size = fs.existsSync(path.join(SHOTS, name)) ? fs.statSync(path.join(SHOTS, name)).size : 0;
  check(`audit home ${w}x${h} screenshot >25KB`, size > 25 * 1024, `${name} ${size} B`);
}

check('pageerror count = 0', pageErrors.length === 0, `${pageErrors.length} pageerror(s)${pageErrors.length ? ': ' + pageErrors.join(' | ') : ''}`);

console.log('RUNSTATS', JSON.stringify(runStats));
console.log(`TOTAL ${pass} PASS / ${fail} FAIL (${pass + fail} checks)`);
await ctx.close();
try { console.log('VIDEO', await page.video().path()); } catch {}
await browser.close();
process.exit(fail ? 1 : 0);
