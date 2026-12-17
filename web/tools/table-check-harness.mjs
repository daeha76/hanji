import { existsSync } from 'node:fs';
// 표 점검 공용 도구 — 헤드리스 Chrome 으로 개발 서버(7711)를 열고, 표 만들기·셀 이동·격자 검사·
// 다시 열기 같은 도우미와 test() 집계를 내준다. table-full-check / table-props-check 가 함께 쓴다.
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
const here = path.dirname(fileURLToPath(import.meta.url));
const require = createRequire(path.join(here, '../.vendor/rhwp-0.9.2/rhwp-studio/package.json'));
const puppeteer = require('puppeteer-core');
// 점검용 브라우저: CHROME 환경 변수 → 플레이라이트 캐시 → 설치된 Chrome 순(헤드리스·임시 프로필이라 화면·평소 프로필은 건드리지 않는다)
const CHROME = process.env.CHROME ?? [
  `${process.env.HOME}/Library/Caches/ms-playwright/chromium-1228/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing`,
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
].find((p) => existsSync(p));
export const browser = await puppeteer.launch({ headless: true, executablePath: CHROME, args: ['--disable-frame-rate-limit'] });
export const page = await browser.newPage();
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



// ── 페이지 쪽 도우미 ──
await page.evaluate(() => {
  const w = window.__wasm; const ih = window.__inputHandler;
  const J = (x) => (typeof x === 'string' ? JSON.parse(x) : x);
  window.__t = {
    mk(rows, cols) { const n = w.getParagraphCount(0) - 1; const L = w.getParagraphLength(0, n); if (L > 0 || n === 0) { w.insertText?.(0, n, L, ''); } const r = w.createTable(0, n, w.getParagraphLength(0, n), rows, cols); ih.afterEdit?.(); return { P: r.paraIdx, C: r.controlIdx }; },
    exists(T) { try { w.getTableDimensions(0, T.P, T.C); return true; } catch { return false; } },
    text(T, i) { const n = w.getCellParagraphCount(0, T.P, T.C, i); const out = []; for (let p = 0; p < n; p++) { const L = w.getCellParagraphLength(0, T.P, T.C, i, p); out.push(L ? w.getTextInCell(0, T.P, T.C, i, p, 0, L) : ''); } return out.join('\n'); },
    snap(T) {
      const d = w.doc; // 다시 열면 문서 객체가 바뀌므로 매번 새로 읽는다
      const dim = J(d.getTableDimensions(0, T.P, T.C)); const cells = [];
      for (let i = 0; i < dim.cellCount; i++) { const a = J(d.getCellInfo(0, T.P, T.C, i)); const p = J(d.getCellProperties(0, T.P, T.C, i)); cells.push({ r: a.row, c: a.col, rs: a.rowSpan, cs: a.colSpan, w: p.width, h: p.height, t: this.text(T, i), i }); }
      cells.sort((x, y) => x.r - y.r || x.c - y.c);
      return { rows: dim.rowCount, cols: dim.colCount, cells };
    },
    key(T) { const s = this.snap(T); return s.rows + 'x' + s.cols + '|' + s.cells.map((c) => `${c.r}.${c.c}.${c.rs}.${c.cs}.${c.w}.${c.h}.${c.t}`).join(' '); },
    grid(T) { // 엔진 격자: 줄마다 칸 경계가 맞고 빈틈·겹침이 없나
      const s = this.snap(T); const b = new Array(s.cols + 1).fill(null); const occ = new Set();
      for (const c of s.cells) for (let r = c.r; r < c.r + c.rs; r++) for (let k = c.c; k < c.c + c.cs; k++) { const id = r + ':' + k; if (occ.has(id)) return 'overlap ' + id; occ.add(id); }
      if (occ.size !== s.rows * s.cols) return 'holes ' + occ.size + '/' + s.rows * s.cols;
      for (let r = 0; r < s.rows; r++) { const row = s.cells.filter((c) => c.r <= r && r < c.r + c.rs).sort((x, y) => x.c - y.c); let x = 0; for (const c of row) { for (const [at, pos] of [[c.c, x], [c.c + c.cs, x + c.w]]) { if (b[at] === null) b[at] = pos; else if (Math.abs(b[at] - pos) > 2) return `row ${r} line ${at} ${b[at]}≠${pos}`; } x += c.w; } }
      return 'ok';
    },
    idx(T, r, c) { return this.snap(T).cells.find((x) => x.r <= r && r < x.r + x.rs && x.c <= c && c < x.c + x.cs).i; },
    go(T, cell, off = 0) { if (ih.cursor.isInCellSelectionMode()) ih.cursor.exitCellSelectionMode(); if (ih.cursor.isInTableObjectSelection?.()) ih.cursor.exitTableObjectSelection(); ih.cellSelectionRenderer?.clear?.(); ih.cursor.moveTo({ sectionIndex: 0, paragraphIndex: T.P, charOffset: off, parentParaIndex: T.P, controlIndex: T.C, cellIndex: cell, cellParaIndex: 0 }); ih.updateCaret(); ih.textarea.focus(); },
    pos() { return ih.cursor.getPosition(); },
    range() { return JSON.stringify(ih.cursor.getSelectedCellRange?.() ?? null); },
    mode() { return ih.cursor.isInCellSelectionMode() ? 'block' : ih.cursor.isInTableObjectSelection?.() ? 'object' : ih.cursor.isInCell() ? 'cell' : 'body'; },
    run(id) { return ih.dispatcher.dispatch(id); },
    rowH(T, r) { return Math.max(...w.getTableCellBboxes(0, T.P, T.C).filter((c) => c.row === r).map((c) => c.h)); },
    dialog() { return document.querySelector('.modal-overlay .dialog-title')?.textContent ?? null; },
    addr() { const e = document.getElementById('sb-cell-addr'); return e && !e.hidden ? e.textContent : '-'; },
    async reopen(fmt) { // 앱이 파일을 여는 길(호스트 load.begin/chunk/commit)로 다시 연다
      const bytes = fmt === 'hwp' ? w.exportHwp() : w.exportHwpx();
      let id = 9000 + Math.floor(Math.random() * 1000);
      const call = async (method, params) => { const my = ++id; window.__deliver({ version: 1, kind: 'request', id: my, method, params }); for (let k = 0; k < 400; k++) { const r = window.__hostMsgs.find((m) => m.kind === 'response' && m.id === my); if (r) { if (!r.ok) throw new Error(method + ': ' + r.error); return r.result; } await new Promise((res) => setTimeout(res, 25)); } throw new Error(method + ' 응답 없음'); };
      await call('load.begin', { fileName: 'rt.' + fmt, byteLength: bytes.length });
      const CH = 48 * 1024;
      for (let off = 0; off < bytes.length; off += CH) { let bin = ''; const part = bytes.subarray(off, off + CH); for (let i = 0; i < part.length; i++) bin += String.fromCharCode(part[i]); await call('load.chunk', { offset: off, bytes: btoa(bin) }); }
      await call('load.commit', {});
      return bytes.length;
    },
    tables() { let n = 0; for (let p = 0; p < w.getParagraphCount(0); p++) for (let c = 0; c < 8; c++) { try { w.getTableDimensions(0, p, c); n++; } catch {} } return n; },
  };
});
export const t = (fn, ...a) => page.evaluate((fn, a) => window.__t[fn](...a), fn, a);
export const wait = (ms = 120) => page.waitForTimeout(ms);
export const key = async (combo, n = 1) => { for (let i = 0; i < n; i++) { await press(combo); await wait(70); } };
export const typeText = async (s) => { await page.keyboard.type(s, { delay: 5 }); await wait(); };
export const results = [];
let errMark = 0;
const pageErrs = [];
page.on('pageerror', (e) => pageErrs.push(e.message));
export const report = (area, name, ok, detail = '') => { results.push({ area, name, ok }); console.log(`${ok ? 'PASS' : 'FAIL'} | ${area} | ${name}${detail ? ' | ' + detail : ''}`); };
export const test = async (area, name, fn) => {
  if (process.env.ONLY && !new RegExp(process.env.ONLY).test(area + ' ' + name)) return;
  errMark = pageErrs.length;
  try { await page.keyboard.press('Escape'); await page.keyboard.press('Escape'); const r = await fn(); const errs = pageErrs.slice(errMark); const ok = r.ok && errs.length === 0; report(area, name, ok, (r.detail ?? '') + (errs.length ? ' errors=' + JSON.stringify(errs.slice(0, 2)) : '')); }
  catch (e) { report(area, name, false, 'exception ' + String(e?.message ?? e).slice(0, 200)); }
};
export const fresh = async (r = 3, c = 3) => { const T = await t('mk', r, c); await wait(150); return T; };
export const undo = async (n = 1) => { await key('Meta+z', n); await wait(200); };
export const redo = async (n = 1) => { await key('Meta+Shift+z', n); await wait(200); };
export const fill = async (T) => { const s = await t('snap', T); for (const c of s.cells) { await t('go', T, c.i); await typeText(`${String.fromCharCode(65 + c.c)}${c.r + 1}`); } await key('Escape'); return t('key', T); };


/** 결과를 집계해 출력하고 종료한다 */
export async function finish() {
  const fails = results.filter((r) => !r.ok);
  console.log(`\n총 ${results.length}개 · 통과 ${results.length - fails.length} · 실패 ${fails.length}`);
  await browser.close();
  process.exit(fails.length ? 1 : 0);
}
