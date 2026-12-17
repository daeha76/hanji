import { existsSync } from 'node:fs';
// 한컴 키 실제 입력 점검 (묶음 3: 보통 모양·다음/이전 글꼴·커서 위치·문단 옮기기, 셀 주소 표시, 칸 크기 조절 뒤 격자 정리) — 데스크톱 호스트(window.rhwpDesktopHost)를 흉내 낸 브라우저에서
// 빈 새 문서에 글을 쳐 넣고 한컴 키를 눌러 문서 결과를 확인한다. 묶음마다 아래에 점검을 덧붙인다.
//
// 실행 (rhwp-studio 개발 서버가 필요하다. 개발 서버는 hwpctrl 플러그인 경로를 찾으므로
// 점검하는 동안만 빈 모듈을 둔다):
//   V=web/.vendor/rhwp-0.9.2; mkdir -p $V/npm/hwpctrl-ocx/src
//   echo 'export const hwpctrlStudioPlugin = null;' > $V/npm/hwpctrl-ocx/src/studio-plugin.mjs
//   (cd $V/rhwp-studio && RHWP_WITHOUT_HWPCTRL=1 RHWP_WITHOUT_AI=1 npx vite --port 7711 --strictPort &)
//   node web/tools/hancom-keys-check.mjs
//   끝나면 개발 서버를 끄고 $V/npm/hwpctrl-ocx 를 지운다.
// 브라우저: 개발 의존성의 puppeteer-core + Playwright가 받아 둔 Chromium(CHROME 환경 변수로 바꿀 수 있음)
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
page.on('console', (m) => { if (m.type() === 'error' || m.type() === 'warning') logs.push(m.text()); });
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

const paras = () => page.evaluate(() => {
  const w = window.__wasm; const n = w.getParagraphCount(0); const out = [];
  for (let i = 0; i < n; i++) out.push(w.getTextRange(0, i, 0, w.getParagraphLength(0, i)));
  return out;
});
const pos = () => page.evaluate(() => window.__inputHandler.getCursorPosition());
const para = (i) => page.evaluate((i) => window.__wasm.getParaPropertiesAt(0, i), i);
const results = [];
const check = (name, ok, detail) => { results.push([ok ? 'PASS' : 'FAIL', name, detail]); };

const ih = (fn, arg) => page.evaluate(fn, arg);
const box = await (await page.$('canvas')).boundingBox();
await page.mouse.click(box.x + box.width / 2, box.y + 150);
await press('Control+End');
await page.keyboard.type('x0'); await press('Enter');
for (const t of ['p1', 'p2', 'p3', 'p4']) { await page.keyboard.type(t); if (t !== 'p4') await press('Enter'); }
let p = await paras();
const base = p.length - 4;
check('준비: 네 문단', JSON.stringify(p.slice(-4)) === '["p1","p2","p3","p4"]', JSON.stringify(p));

// 문단 옮기기: p2 를 가운데 정렬하고 아래로 → p1 p3 p2 p4, 정렬·커서 유지, 되돌리기 한 번
await press('ArrowUp'); await press('ArrowUp');
await press('Control+Shift+c');
const u0 = await ih(() => window.__inputHandler.history.undoStack.length);
await press('Alt+Shift+ArrowDown');
p = await paras(); let cp = await pos();
const align = await para(base + 2);
check('⌥⇧↓ 문단 아래로', JSON.stringify(p.slice(-4)) === '["p1","p3","p2","p4"]' && cp.paragraphIndex === base + 2 && align.alignment === 'center', JSON.stringify({ p, cp, align: align.alignment }));
await press('Alt+Shift+ArrowUp'); await press('Alt+Shift+ArrowUp');
p = await paras(); cp = await pos();
check('⌥⇧↑ 두 번 문단 위로', JSON.stringify(p.slice(-4)) === '["p2","p1","p3","p4"]' && cp.paragraphIndex === base && (await para(base)).alignment === 'center', JSON.stringify({ p, cp }));
await press('Alt+Shift+ArrowUp');
p = await paras();
check('⌥⇧↑ 첫 문단(구역 정의) 위로는 옮기지 않음', JSON.stringify(p.slice(-5)) === '["x0","p2","p1","p3","p4"]', JSON.stringify(p));
await press('Control+End'); await press('Alt+Shift+ArrowUp');
p = await paras(); cp = await pos();
check('⌥⇧↑ 마지막 문단도 옮김(빈 문단 안 남김)', JSON.stringify(p.slice(-4)) === '["p2","p1","p4","p3"]' && p.length === base + 4 && cp.paragraphIndex === base + 2, JSON.stringify({ p, cp }));
await press('Alt+Shift+ArrowDown'); await press('Alt+Shift+ArrowDown');
p = await paras();
check('⌥⇧↓ 마지막 문단에서는 그대로', JSON.stringify(p.slice(-4)) === '["p2","p1","p3","p4"]' && p.length === base + 4, JSON.stringify(p));
// 여러 문단 선택해서 옮기기
await press('Home'); await press('Shift+ArrowUp'); await press('Alt+Shift+ArrowUp');
p = await paras();
check('⌥⇧↑ 선택한 두 문단을 함께', JSON.stringify(p.slice(-4)) === '["p2","p3","p4","p1"]', JSON.stringify(p));
const u1 = await ih(() => window.__inputHandler.history.undoStack.length);
for (let i = 0; i < u1 - u0; i++) await press('Control+z');
p = await paras();
check('되돌리기로 원래 순서', JSON.stringify(p.slice(-4)) === '["p1","p2","p3","p4"]', JSON.stringify(p));

// 보통 모양: p1 을 진하게+기울임 → ⌥⇧C 로 해제
const props = () => ih(() => { const h = window.__inputHandler; return h.getCharPropertiesAtCursor(); });
await ih(() => { const h = window.__inputHandler; h.cursor.clearSelection(); });
await page.evaluate((b) => { const h = window.__inputHandler; h.cursor.moveTo({ sectionIndex: 0, paragraphIndex: b, charOffset: 0 }); h.updateCaret(); }, base);
await press('Shift+End'); await press('Alt+Shift+b'); await press('Alt+Shift+i');
await press('End'); let c0 = await props();
await press('Home'); await press('Shift+End'); await press('Alt+Shift+c'); await press('End');
let c1 = await props();
check('⌥⇧C 보통 모양(진하게·기울임 해제, 글꼴 그대로)', c0.bold && c0.italic && !c1.bold && !c1.italic && c1.fontFamily === c0.fontFamily, JSON.stringify({ c0: [c0.bold, c0.italic, c0.fontFamily], c1: [c1.bold, c1.italic, c1.fontFamily] }));

// 다음/이전 글꼴
await press('Home'); await press('Shift+End'); await press('Alt+Shift+f'); await press('End');
const f1 = (await props()).fontFamily;
await press('Home'); await press('Shift+End'); await press('Alt+Shift+g'); await press('End');
const f2 = (await props()).fontFamily;
const list = await ih(() => Array.from(document.querySelector('#font-name').options).map((o) => o.value).filter(Boolean));
check('⌥⇧F 다음 글꼴 / ⌥⇧G 이전 글꼴', f1 !== c1.fontFamily && f2 === c1.fontFamily && list.indexOf(f1) === (list.indexOf(c1.fontFamily) + 1) % list.length, JSON.stringify({ from: c1.fontFamily, f1, f2, n: list.length }));

// 이전/다음 커서 위치: p4 끝 → ⌃Home(문서 처음) → ⌃= 로 p4, ⌃⇧= 로 다시 처음
await press('Control+End'); const e0 = await pos();
await press('Control+Home'); await page.waitForTimeout(30); const h0 = await pos();
await press('Control+='); await page.waitForTimeout(30); const b1 = await pos();
await press('Control+Shift+='); await page.waitForTimeout(30); const b2 = await pos();
check('⌃= 이전 커서 위치 / ⌃⇧= 다음 커서 위치', b1.paragraphIndex === e0.paragraphIndex && b1.charOffset === e0.charOffset && b2.paragraphIndex === h0.paragraphIndex, JSON.stringify({ e0, h0, b1, b2 }));
await press('Meta+='); await page.waitForTimeout(100);
const b3 = await pos();
check('⌘= 는 그대로 확대(커서 안 움직임)', b3.paragraphIndex === b2.paragraphIndex, JSON.stringify({ b2, b3 }));
await press('Meta+-');

// 셀 주소: 표 안이면 상태 표시줄에 A1 식 주소, 셀 블록이면 범위
const T = await page.evaluate(() => { const w = window.__wasm; const ih = window.__inputHandler; const n = w.getParagraphCount(0) - 1; const r = w.createTable(0, n, w.getParagraphLength(0, n), 3, 3); ih.afterEdit?.(); return { P: r.paraIdx, C: r.controlIdx }; });
const goCell = (cell) => page.evaluate(({ T, cell }) => { const ih = window.__inputHandler; ih.cursor.moveTo({ sectionIndex: 0, paragraphIndex: T.P, charOffset: 0, parentParaIndex: T.P, controlIndex: T.C, cellIndex: cell, cellParaIndex: 0 }); ih.updateCaret(); ih.textarea.focus(); }, { T, cell });
const addr = async () => { await page.waitForTimeout(80); return page.evaluate(() => { const e = document.getElementById('sb-cell-addr'); return e && !e.hidden ? e.textContent : '-'; }); };
const A = {};
await press('Control+Home'); A.body = await addr();
await goCell(4); A.c4 = await addr();
await goCell(8); A.c8 = await addr();
await goCell(4); await press('F5'); A.f5 = await addr();
await press('F5'); await press('ArrowRight'); await press('ArrowDown'); A.ext = await addr();
await press('Escape'); A.esc = await addr();
check('셀 주소 표시(본문 없음 / B2 / C3 / 블록 B2:C3)', JSON.stringify(A) === '{"body":"-","c4":"B2","c8":"C3","f5":"B2","ext":"B2:C3","esc":"B2"}', JSON.stringify(A));

// 셀 하나 크기 조절을 갔다가 제자리로 → 격자 칸이 늘어난 채 남지 않고, 주소도 보이는 칸 기준
await goCell(1); await page.waitForTimeout(100); await press('F5'); await page.waitForTimeout(100);
const f5mode = await page.evaluate(() => window.__inputHandler.cursor.isInCellSelectionMode());
const cols = () => page.evaluate((T) => window.__wasm.getTableDimensions(0, T.P, T.C).colCount, T);
await press('Alt+ArrowRight'); await press('Alt+ArrowRight');
const wide = await cols();
await press('Alt+ArrowLeft'); await press('Alt+ArrowLeft');
const back = await cols();
await press('ArrowRight'); const rAddr = await addr();
await press('Escape');
check('⌥→ 후 ⌥← 제자리면 칸이 늘어난 채 남지 않음 · 주소 C1', wide === 4 && back === 3 && rAddr === 'C1', JSON.stringify({ f5mode, wide, back, rAddr }));

for (const [s, n, d] of results) console.log(`${s} | ${n} | ${String(d).slice(0, 300)}`);
console.log('console errors/warnings:', JSON.stringify(logs.slice(0, 10)));
await browser.close();
