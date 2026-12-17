import { existsSync } from 'node:fs';
// 표 셀 하나 크기 조절(⌥+←/→) 무작위 점검 — 나눈 셀·합친 셀 표에서 여러 번 이어 조절해도
// "고른 셀의 경계와 그 선을 함께 쓰는 셀만 움직이고 나머지는 그대로"인지, 엔진 격자가 줄마다 맞는지,
// 키가 무반응으로 멈추지 않는지, ⌘Z 한 번이 이어 누른 조절 전체를 되돌리는지 본다.
// 끝 칸은 표 오른쪽 끝이라 모든 줄 끝 셀이 함께 움직이는 것이 정상이다.
//
// 실행: 개발 서버 준비는 hancom-keys-check.mjs 첫머리와 같다. 그다음
//   node web/tools/table-resize-check.mjs        (SEEDS=1,7,3 STEPS=25 로 바꿀 수 있음)
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
const here = path.dirname(fileURLToPath(import.meta.url));
const require = createRequire(path.join(here, '../.vendor/rhwp-0.9.2/rhwp-studio/package.json'));
const puppeteer = require('puppeteer-core');
const CHROME = process.env.CHROME ?? [
  `${process.env.HOME}/Library/Caches/ms-playwright/chromium-1228/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing`,
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
].find((p) => existsSync(p));
const browser = await puppeteer.launch({ headless: true, executablePath: CHROME, args: ['--disable-frame-rate-limit'] });
const page = await browser.newPage();
await page.setViewport({ width: 1200, height: 900 });
const press = async (combo) => {
  const parts = combo.split('+'); const k = parts.pop(); const mods = parts;
  for (const m of mods) await page.keyboard.down(m);
  await page.keyboard.press(k.length === 1 && mods.includes('Shift') ? k.toUpperCase() : k);
  for (const m of mods.reverse()) await page.keyboard.up(m);
};
page.waitForTimeout = (ms) => new Promise((r) => setTimeout(r, ms));
const logs = [];
page.on('dialog', async (d) => { console.log('JS dialog:', d.type(), d.message().slice(0, 120)); await d.dismiss(); });
page.on('console', (m) => { logs.push(m.type()+': '+m.text()); });
await page.evaluateOnNewDocument(() => {
  const listeners = new Set();
  window.__hostMsgs = [];
  window.rhwpDesktopHost = Object.freeze({
    version: 1,
    postMessage(m) { window.__hostMsgs.push(m); },
    subscribe(l) { listeners.add(l); return () => listeners.delete(l); },
  });
  window.__deliver = (m) => { for (const l of listeners) l(m); };
});
await page.goto('http://127.0.0.1:7711/');
for (let i = 0; i < 60; i++) { const ok = await page.evaluate(() => (window.__hostMsgs || []).some((m) => m.kind === 'event' && m.event === 'ready')).catch(() => false); if (ok) break; await new Promise((r) => setTimeout(r, 1000)); if (i === 59) { console.log('no ready', await page.evaluate(() => JSON.stringify(window.__hostMsgs))); process.exit(2); } }
await page.waitForFunction('!!window.__inputHandler', { timeout: 30000 });
await page.waitForTimeout(800);



const SEEDS = (process.env.SEEDS ?? '1,7,3').split(',').map(Number);
const STEPS = Number(process.env.STEPS ?? 25);
let fails = 0;
const report = (name, ok, detail) => { console.log(`${ok ? 'PASS' : 'FAIL'} | ${name} | ${detail}`); if (!ok) fails++; };
const press2 = async (k, mods = []) => { for (const m of mods) await page.keyboard.down(m); await page.keyboard.press(k); for (const m of [...mods].reverse()) await page.keyboard.up(m); await page.waitForTimeout(80); };

const newTable = (shape) => page.evaluate((shape) => {
  const w = window.__wasm; const ih = window.__inputHandler; const n = w.getParagraphCount(0) - 1;
  const r = w.createTable(0, n, w.getParagraphLength(0, n), 4, 5);
  if (shape === 'split') w.doc.splitTableCellInto(0, r.paraIdx, r.controlIdx, 1, 1, 2, 2, true, false);
  if (shape === 'merge') { w.doc.mergeTableCells(0, r.paraIdx, r.controlIdx, 0, 1, 1, 2); w.doc.mergeTableCells(0, r.paraIdx, r.controlIdx, 2, 3, 3, 3); }
  ih.afterEdit?.();
  return { P: r.paraIdx, C: r.controlIdx };
}, shape);
const heights = (T) => page.evaluate(({ T }) => { const d = window.__wasm.doc; const n = JSON.parse(d.getTableDimensions(0, T.P, T.C)).cellCount; const o = []; for (let i = 0; i < n; i++) o.push(JSON.parse(d.getCellProperties(0, T.P, T.C, i)).height); return o.join(','); }, { T });
const rowH = (T, row) => page.evaluate(({ T, row }) => Math.max(...window.__wasm.getTableCellBboxes(0, T.P, T.C).filter((c) => c.row === row).map((c) => c.h)), { T, row });
const goCell = (T, cell) => page.evaluate(({ T, cell }) => { const ih = window.__inputHandler; ih.cursor.moveTo({ sectionIndex: 0, paragraphIndex: T.P, charOffset: 0, parentParaIndex: T.P, controlIndex: T.C, cellIndex: cell, cellParaIndex: 0 }); ih.updateCaret(); ih.textarea.focus(); }, { T, cell });
const snap = (T) => page.evaluate(({ T }) => { const o = {}; for (const c of window.__wasm.getTableCellBboxes(0, T.P, T.C)) o[c.cellIdx] = [c.row, +c.x.toFixed(1), +(c.x + c.w).toFixed(1)]; return o; }, { T });
const stored = (T) => page.evaluate(({ T }) => { const d = window.__wasm.doc; const n = JSON.parse(d.getTableDimensions(0, T.P, T.C)).cellCount; const o = []; for (let i = 0; i < n; i++) { const a = JSON.parse(d.getCellInfo(0, T.P, T.C, i)); const p = JSON.parse(d.getCellProperties(0, T.P, T.C, i)); o.push(`${a.row}.${a.col}.${a.rowSpan}.${a.colSpan}.${p.width}`); } return o.join(' '); }, { T });
const gridOk = (T) => page.evaluate(({ T }) => { const d = window.__wasm.doc; const dim = JSON.parse(d.getTableDimensions(0, T.P, T.C)); const cs = []; for (let i = 0; i < dim.cellCount; i++) { const a = JSON.parse(d.getCellInfo(0, T.P, T.C, i)); cs.push({ ...a, w: JSON.parse(d.getCellProperties(0, T.P, T.C, i)).width }); }
  const b = new Array(dim.colCount + 1).fill(null);
  for (let r = 0; r < dim.rowCount; r++) { const row = cs.filter((c) => c.row <= r && r < c.row + c.rowSpan).sort((x, y) => x.col - y.col); let col = 0, x = 0; for (const c of row) { if (c.col !== col) return false; for (const [at, pos] of [[col, x], [c.col + c.colSpan, x + c.w]]) { if (b[at] === null) b[at] = pos; else if (Math.abs(b[at] - pos) > 2) return false; } x += c.w; col = c.col + c.colSpan; } if (col !== dim.colCount) return false; }
  for (let i = 0; i < dim.colCount; i++) if (b[i + 1] - b[i] <= 2) return false; // 폭 0 칸 없음
  return true; }, { T });

for (const shape of ['split', 'merge']) {
  for (const seed0 of SEEDS) {
    const T = await newTable(shape);
    let seed = seed0; const rnd = (n) => { seed = (seed * 1103515245 + 12345) % 2147483648; return (seed >> 16) % n; };
    let bad = 0, stuck = 0; const hist = []; const notes = [];
    for (let step = 0; step < STEPS; step++) {
      const ids = Object.keys(await snap(T)).map(Number);
      const target = ids[rnd(ids.length)]; const dir = rnd(2) ? 'ArrowRight' : 'ArrowLeft'; const n = 1 + rnd(3);
      const before = await snap(T);
      await goCell(T, target); await press2('F5'); for (let k = 0; k < n; k++) await press2(dir, ['Alt']); await press2('Escape');
      const after = await snap(T); hist.push([target, dir, n]);
      const oldX = before[target][2], newX = after[target][2];
      const moved = Math.abs(newX - oldX) > 0.5;
      const wrong = Object.keys(after).filter((k) => { const [, l0, r0] = before[k], [, l1, r1] = after[k];
        const okL = Math.abs(l1 - l0) <= 0.5 || (Math.abs(l0 - oldX) <= 1 && Math.abs(l1 - newX) <= 1);
        const okR = Math.abs(r1 - r0) <= 0.5 || (Math.abs(r0 - oldX) <= 1 && Math.abs(r1 - newX) <= 1);
        return !(okL && okR); });
      const grid = await gridOk(T);
      if (!moved && wrong.length === 0 && grid) { stuck++; notes.push(`멈춤 ${JSON.stringify(hist)}`); continue; }
      if (!moved || wrong.length || !grid) { bad++; notes.push(`엉뚱 ${JSON.stringify(hist)} 칸=${wrong} 격자=${grid}`); }
    }
    report(`${shape === 'split' ? '나눈 셀' : '합친 셀'} 표 무작위 ${STEPS}번 (seed ${seed0})`, bad === 0 && stuck === 0, `엉뚱=${bad} 멈춤=${stuck} ${notes.slice(0, 1).join(' ')}`);
  }
}

// 되돌리기: 셀 하나를 이어 눌러 조절한 뒤 ⌘Z 한 번이면 조절 전 저장 상태로
{
  const T = await newTable('split');
  const ids = Object.keys(await snap(T)).map(Number);
  const s0 = await stored(T);
  await goCell(T, ids[2]); await press2('F5'); for (let k = 0; k < 4; k++) await press2('ArrowLeft', ['Alt']); await press2('Escape');
  const s1 = await stored(T);
  await press2('z', ['Meta']); await page.waitForTimeout(200);
  const s2 = await stored(T);
  await press2('z', ['Meta', 'Shift']); await page.waitForTimeout(200);
  const s3 = await stored(T);
  report('⌘Z 한 번에 이어 누른 조절 전체 되돌림 · ⌘⇧Z 다시', s1 !== s0 && s2 === s0 && s3 === s1, JSON.stringify({ changed: s1 !== s0, undo: s2 === s0, redo: s3 === s1 }));
}

// F5 뒤 Shift+방향키 = 블록 넓히기. 표 크기·높이는 그대로여야 한다(사용자 신고 2026-12-15)
for (const shape of ['', 'split', 'merge']) {
  const T = await newTable(shape);
  const ids = Object.keys(await snap(T)).map(Number);
  const h0 = await heights(T); const s0 = await stored(T);
  await goCell(T, ids[0]); await press2('F5');
  const seq = [['ArrowRight'], ['ArrowDown'], ['ArrowDown'], ['ArrowRight'], ['ArrowLeft'], ['ArrowUp']];
  const ranges = [];
  for (const [k] of seq) { await press2(k, ['Shift']); ranges.push(await page.evaluate(() => { const r = window.__inputHandler.cursor.getSelectedCellRange(); return r ? (r.endRow - r.startRow + 1) * (r.endCol - r.startCol + 1) : 0; })); }
  await press2('Escape');
  const same = (await stored(T)) === s0 && (await heights(T)) === h0;
  report(`F5 + Shift+방향키 블록 넓히기 (${shape || '일반'})`, same && ranges[2] > ranges[0] && ranges[2] > 1, JSON.stringify({ same, ranges }));
}

// 셀에 글을 넣어 높아졌다가 지우면 다시 줄어든다
{
  const T = await newTable('');
  await goCell(T, 0);
  const h0 = await rowH(T, 0);
  for (let i = 0; i < 4; i++) { await page.keyboard.type('가나다'); await page.keyboard.press('Enter'); }
  await page.waitForTimeout(200);
  const h1 = await rowH(T, 0);
  for (let i = 0; i < 30; i++) await page.keyboard.press('Backspace');
  await page.waitForTimeout(300);
  const h2 = await rowH(T, 0);
  report('글 넣어 높아진 줄 → 지우면 원래 높이', h1 > h0 + 20 && Math.abs(h2 - h0) < 1, JSON.stringify({ h0, h1, h2 }));
}

const errs = logs.filter((l) => l.startsWith('error'));
console.log('console errors:', JSON.stringify(errs.slice(0, 5)));
await browser.close();
console.log(fails === 0 ? '모두 통과' : `실패 ${fails}`);
process.exit(fails === 0 ? 0 : 1);
