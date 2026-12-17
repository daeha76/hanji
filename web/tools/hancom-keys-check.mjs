import { existsSync } from 'node:fs';
// 한컴 키 실제 입력 점검 — 데스크톱 호스트(window.rhwpDesktopHost)를 흉내 낸 브라우저에서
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

// 앱이 처음 띄우는 빈 새 문서를 쓴다. 본문 클릭으로 포커스
const box = await (await page.$('canvas')).boundingBox();
await page.mouse.click(box.x + box.width / 2, box.y + 150);
await page.evaluate(() => { const ih = window.__inputHandler; (ih.focusTextarea || ih.focus)?.call(ih); });
await press('Control+End');
await page.keyboard.type('aaa'); await press('Enter');
await page.keyboard.type('bbb'); await press('Enter');
await page.keyboard.type('ccc');
let p = await paras();
check('준비: 세 문단', JSON.stringify(p.slice(-3)) === '["aaa","bbb","ccc"]', JSON.stringify(p));

// 1. Ctrl+Y 한 줄 지우기 (bbb 줄)
await press('ArrowUp');
await press('Control+y');
p = await paras();
check('Ctrl+Y 가운데 줄 지우기', JSON.stringify(p.slice(-2)) === '["aaa","ccc"]', JSON.stringify(p));

// 2. Alt+Y 줄 뒤 지우기 (ccc 의 1번째 글자 뒤부터)
await press('Control+End');
await press('Home'); await press('ArrowRight');
await press('Alt+y');
p = await paras();
check('Alt+Y 줄 뒤 지우기', p[p.length - 1] === 'c', JSON.stringify(p));

// 3. Alt+Home / Alt+End (긴 문단에서 줄이 여러 개)
await press('Enter');
await page.keyboard.type('long '.repeat(60));
const last = (await paras()).length - 1;
const len = (await paras())[last].length;
await press('ArrowUp');
const midLine = await pos();
await press('Alt+Home');
let c = await pos();
check('Alt+Home 문단 처음', c.paragraphIndex === last && c.charOffset === 0, JSON.stringify({ midLine: midLine.charOffset, c }));
await press('Alt+End');
c = await pos();
check('Alt+End 문단 끝', c.paragraphIndex === last && c.charOffset === len, JSON.stringify({ len, c: c.charOffset }));
// 대조: 일반 Home 은 줄 처음 (문단 처음 아님)
await press('Home');
c = await pos();
check('대조: Home 은 줄 처음', c.charOffset > 0, String(c.charOffset));

// 4. Ctrl+Y 여러 줄 문단의 마지막 줄 → 그 줄만 지움
const before = (await paras())[last];
await press('Control+y');
const after = (await paras())[last] ?? '';
check('Ctrl+Y 여러 줄 문단 끝 줄', after.length > 0 && after.length < before.length && before.startsWith(after), `${before.length}→${after.length}`);

// 5. 문단 여백
const ml0 = (await para(last)).marginLeftPx ?? 0;
for (let i = 0; i < 3; i++) await press('Control+Alt+F6');
const ml1 = (await para(last)).marginLeftPx ?? 0;
check('Ctrl+Alt+F6 ×3 왼쪽 여백 +3pt', Math.abs((ml1 - ml0) * 0.75 - 3) < 0.05, `${ml0}px→${ml1}px`);
await press('Control+Shift+E');
const ml2 = (await para(last)).marginLeftPx ?? 0;
check('Ctrl+Shift+E 왼쪽 여백 -1pt', Math.abs((ml2 - ml1) * 0.75 + 1) < 0.05, `${ml1}px→${ml2}px`);
const mr0 = (await para(last)).marginRightPx ?? 0;
await press('Control+F8');
const pp = await para(last);
check('Ctrl+F8 양쪽 여백 +1pt', Math.abs(((pp.marginRightPx ?? 0) - mr0) * 0.75 - 1) < 0.05 && Math.abs(((pp.marginLeftPx ?? 0) - ml2) * 0.75 - 1) < 0.05, JSON.stringify({ ml: pp.marginLeftPx, mr: pp.marginRightPx }));
const fontPt = (await page.evaluate(() => window.__inputHandler.getCharProperties().fontSize)) / 100;
await press('Control+F6');
const ind = (await para(last)).indentPx ?? 0;
check('Ctrl+F6 첫 줄 한 글자 들여쓰기', Math.abs(ind * 0.75 - fontPt) < 0.05, `${ind}px, 글자 ${fontPt}pt`);
await press('Control+F5');
const ind2 = (await para(last)).indentPx ?? 0;
check('Ctrl+F5 다시 내어쓰기', Math.abs(ind2) < 0.05, `${ind2}px`);
// 되돌리기
await press('Control+z');
check('Ctrl+Z 되돌리기', Math.abs(((await para(last)).indentPx ?? 0) * 0.75 - fontPt) < 0.05, 'indent 복원');

// 6. 한 쪽 앞/뒤 — 쪽을 늘린다
await press('Control+End');
for (let i = 0; i < 80; i++) await press('Enter');
const pages = await page.evaluate(() => window.__wasm.pageCount);
await press('Control+Home');
const pg = () => page.evaluate(() => window.__inputHandler.cursor.getRect().pageIndex);
const pg0 = await pg();
await press('Alt+PageDown');
const pg1 = await pg();
await press('Alt+PageUp');
const pg2 = await pg();
check('Alt+PgDn/PgUp 쪽 이동', pages >= 2 && pg0 === 0 && pg1 === 1 && pg2 === 0, JSON.stringify({ pages, pg0, pg1, pg2 }));

// 7. Ctrl+Shift+Z 다시 실행은 여전히 동작
await press('Control+z');
const cnt1 = (await paras()).length;
await press('Control+Shift+z');
const cnt2 = (await paras()).length;
check('Ctrl+Shift+Z 다시 실행', cnt2 !== cnt1, `${cnt1}→${cnt2}`);

// 8. 표 셀 안: Ctrl+Y, Alt+Home/End
await press('Control+End');
await press('Enter');
const t = await page.evaluate(() => {
  const w = window.__wasm; const ih = window.__inputHandler;
  const n = w.getParagraphCount(0) - 1;
  const r = w.createTable(0, n, 0, 1, 1);
  w.refreshLayout?.(); ih.afterEdit?.();
  const cellPos = { sectionIndex: 0, paragraphIndex: r.paraIdx, charOffset: 0, parentParaIndex: r.paraIdx, controlIndex: r.controlIdx, cellIndex: 0, cellParaIndex: 0 };
  ih.cursor.moveTo(cellPos); ih.updateCaret();
  return r;
});
await press('End');
await page.keyboard.type('x1'); await press('Enter'); await page.keyboard.type('x2'); await press('Enter'); await page.keyboard.type('x3');
const cellTexts = () => page.evaluate((t) => { const w = window.__wasm; const n = w.getCellParagraphCount(0, t.paraIdx, t.controlIdx, 0); const o = []; for (let i = 0; i < n; i++) o.push(w.getTextInCell(0, t.paraIdx, t.controlIdx, 0, i, 0, w.getCellParagraphLength(0, t.paraIdx, t.controlIdx, 0, i))); return o; }, t);
const c0 = await cellTexts();
await press('ArrowUp');
await press('Control+y');
const c1 = await cellTexts();
check('셀: Ctrl+Y 가운데 줄', JSON.stringify(c0) === '["x1","x2","x3"]' && JSON.stringify(c1) === '["x1","x3"]', JSON.stringify([c0, c1]));
await press('Alt+End');
let cp = await pos();
check('셀: Alt+End 셀 문단 끝', cp.parentParaIndex === t.paraIdx && cp.charOffset === 2, JSON.stringify(cp));
await press('Alt+Home');
cp = await pos();
check('셀: Alt+Home 셀 문단 처음', cp.parentParaIndex === t.paraIdx && cp.charOffset === 0, JSON.stringify(cp));

// ── 묶음 2 ─────────────────────────────────────────────
// 9. 표 안 Ctrl+Enter 줄 추가 / Ctrl+Backspace 줄 지우기 (셀 커서 상태 그대로)
const dims = () => page.evaluate((t) => window.__wasm.getTableDimensions(0, t.paraIdx, t.controlIdx), t);
const paraCount = () => page.evaluate(() => window.__wasm.getParagraphCount(0));
const d0 = await dims(); const pc0 = await paraCount();
await press('Control+Enter');
const d1 = await dims(); const pc1 = await paraCount();
check('표: Ctrl+Enter 줄 추가', d1.rowCount === d0.rowCount + 1 && pc1 === pc0, JSON.stringify({ d0: d0.rowCount, d1: d1.rowCount, pc0, pc1 }));
await press('Control+Backspace');
const d2 = await dims();
check('표: Ctrl+Backspace 줄 지우기', d2.rowCount === d0.rowCount, JSON.stringify({ d2: d2.rowCount }));
// ── 대화상자 밑줄 글자 키 (셀 나누기: 줄 수(R)·칸 수(C)·줄 높이를 같게(H)·나누기(D)) ──
await page.evaluate((t) => { const ih = window.__inputHandler; ih.cursor.moveTo({ sectionIndex: 0, paragraphIndex: t.paraIdx, charOffset: 0, parentParaIndex: t.paraIdx, controlIndex: t.controlIdx, cellIndex: 0, cellParaIndex: 0 }); ih.updateCaret(); }, t);
await page.evaluate(() => window.__inputHandler.dispatcher.dispatch('table:cell-split'));
await page.waitForTimeout(300);
const dlg = () => page.evaluate(() => {
  const q = (id) => document.getElementById(id);
  const rows = [...document.querySelectorAll('.modal-overlay input[type=checkbox]')].map((c) => c.checked);
  return { open: !!document.querySelector('.modal-overlay'), rowCheck: q('csd-row-check')?.checked, colCheck: q('csd-col-check')?.checked, checks: rows, active: document.activeElement?.id || document.activeElement?.tagName };
});
const m0 = await dlg();
await press('r');                    // 글자만: 줄 수 체크
const m1 = await dlg();
await press('Alt+c');                // Option+글자: 칸 수 체크 해제
const m2 = await dlg();
await press('h');                    // 줄 높이를 같게
const m3 = await dlg();
check('대화상자: R·Option+C·H 로 항목 선택', m0.open && !m0.rowCheck && m1.rowCheck && m2.colCheck === !m1.colCheck && m3.checks.filter(Boolean).length === m2.checks.filter(Boolean).length + 1, JSON.stringify({ m0, m1, m2, m3 }));
const sd0 = await dims();
await press('d');                    // 나누기(D)
await page.waitForTimeout(300);
const sd1 = await dims();
check('대화상자: D 로 나누기 실행', !(await dlg()).open && sd1.rowCount === sd0.rowCount * 2, JSON.stringify({ d0: sd0.rowCount, d1: sd1.rowCount }));
const afterSplitFocus = await page.evaluate(() => document.activeElement?.dataset?.rhwpEditorInput !== undefined);
check('대화상자: 닫힌 뒤 편집기로 포커스 복귀', afterSplitFocus, '');
await press('Control+z');
// Enter 로 나누기 실행 (줄 수를 고른 뒤)
await page.evaluate(() => window.__inputHandler.dispatcher.dispatch('table:cell-split'));
await page.waitForTimeout(300);
const se0 = await dims(); await press('r'); await press('Enter'); await page.waitForTimeout(300);
const se1 = await dims(); const seOpen = (await dlg()).open;
const seNone = await (async () => { if (seOpen) { await press('Escape'); } await page.evaluate(() => window.__inputHandler.dispatcher.dispatch('table:cell-split')); await page.waitForTimeout(300); await press('Enter'); await page.waitForTimeout(200); const o = (await dlg()).open; const ae = await page.evaluate(() => document.activeElement?.tagName + '#' + document.activeElement?.id); if (o) await press('Escape'); return { o, ae }; })();
check('대화상자: Enter 로 나누기 실행', !seOpen && se1.rowCount === se0.rowCount * 2, JSON.stringify({ se0: se0.rowCount, se1: se1.rowCount, seOpen, seNone }));
await press('Control+z');
// 모달 지킴이: 셀 나누기 창이 뜨면 포커스가 창 안으로, 문서로 키가 새지 않고 Esc 로 닫힌다
const cellText0 = await cellTexts();
await page.evaluate(() => window.__inputHandler.dispatcher.dispatch('table:cell-split'));
await page.waitForTimeout(300);
const inside = await page.evaluate(() => !!document.activeElement?.closest('.modal-overlay'));
await press('Escape');
const closed1 = await page.evaluate(() => !document.querySelector('.modal-overlay'));
await page.evaluate(() => window.__inputHandler.dispatcher.dispatch('table:cell-split'));
await page.waitForTimeout(300);
await page.evaluate(() => window.__inputHandler.textarea.focus()); // 포커스를 억지로 문서로
await press('q'); await press('Alt+r'); await press('ArrowLeft');
const cellText1 = await cellTexts();
await page.evaluate(() => window.__inputHandler.textarea.focus());
await press('Escape');
const closed2 = await page.evaluate(() => !document.querySelector('.modal-overlay'));
check('모달: 포커스 창 안·Esc 닫기·문서로 키 안 샘', inside && closed1 && closed2 && JSON.stringify(cellText0) === JSON.stringify(cellText1), JSON.stringify({ inside, closed1, closed2, cellText0, cellText1 }));
// 대조: 이름 입력칸 있는 대화상자에서는 글자가 그대로 입력된다 (책갈피)
await page.evaluate(() => window.__inputHandler.dispatcher.dispatch('insert:bookmark'));
await page.waitForTimeout(300);
const inp = await page.evaluate(() => { const a = document.activeElement; return a?.tagName === 'INPUT' && a.type === 'text'; });
if (inp) {
  await page.keyboard.type('rd');
  const v = await page.evaluate(() => document.activeElement.value);
  check('대조: 텍스트 입력칸에서는 글자 입력', v.endsWith('rd'), v);
}
await press('Escape');


// 본문 첫 문단으로
await page.evaluate(() => { const ih = window.__inputHandler; ih.cursor.moveTo({ sectionIndex: 0, paragraphIndex: 0, charOffset: 0 }); ih.updateCaret(); });
await page.keyboard.type('xyz');
const charAt = (off) => page.evaluate((off) => window.__wasm.getCharPropertiesAt(0, 0, off), off);
const selectXyz = async () => { await press('Home'); for (let i = 0; i < 3; i++) await press('Shift+ArrowRight'); };

// 6. 글자색 Ctrl+M,R / Ctrl+M,B / Ctrl+M,K
await selectXyz();
await press('Control+m'); await press('r');
const red = (await charAt(1)).textColor;
await press('Control+m'); await press('b');
const blue = (await charAt(1)).textColor;
await press('Control+m'); await press('k');
const black = (await charAt(1)).textColor;
const outside = (await charAt(4)).textColor;
check('글자색 Ctrl+M,R/B/K', red?.toLowerCase() === '#ff0000' && blue?.toLowerCase() === '#0000ff' && black?.toLowerCase() === '#000000', JSON.stringify({ red, blue, black, outside }));

// 7. 첨자 순환 Ctrl+Alt+A
const sc = async () => { const c = await charAt(1); return `${c.superscript ? 'sup' : ''}${c.subscript ? 'sub' : ''}` || 'normal'; };
const seq = [];
for (let i = 0; i < 3; i++) { await press('Control+Alt+a'); seq.push(await sc()); }
check('Ctrl+Alt+A 위→아래→보통', seq.join(',') === 'sup,sub,normal', seq.join(','));

// 8. 날짜/시간 문자열 Ctrl+K,D
await press('End');
await press('Control+k'); await press('d');
const today = await page.evaluate(() => { const d = new Date(); const w = '일월화수목금토'[d.getDay()]; return `${d.getFullYear()}년 ${d.getMonth() + 1}월 ${d.getDate()}일 ${w}요일`; });
const p0 = (await paras())[0];
check('Ctrl+K,D 날짜 문자열', p0.endsWith(today), JSON.stringify({ p0, today }));

// 10. 구역 나누기 Alt+Shift+Enter (문단 가운데에서)
await press('Home'); for (let i = 0; i < 3; i++) await press('ArrowRight');
const pages0 = await page.evaluate(() => window.__wasm.pageCount);
const secs = () => page.evaluate(() => window.__wasm.doc.getSectionCount());
const sec0 = await secs();
await press('Alt+Shift+Enter');
const sec1 = await secs();
const pages1 = await page.evaluate(() => window.__wasm.pageCount);
const c10 = await pos();
const s0 = await page.evaluate(() => { const w = window.__wasm; return [w.getParagraphCount(0), w.getTextRange(0, 0, 0, w.getParagraphLength(0, 0))]; });
const s1 = await page.evaluate(() => { const w = window.__wasm; return w.getTextRange(1, 0, 0, Math.min(6, w.getParagraphLength(1, 0))); });
check('Alt+Shift+Enter 구역 나누기', sec1 === sec0 + 1 && s0[0] === 1 && s0[1] === 'xyz' && s1 === 'aaa202' && pages1 === pages0 + 1 && c10.sectionIndex === 1 && c10.paragraphIndex === 0 && c10.charOffset === 0,
  JSON.stringify({ sec0, sec1, s0, s1, pages0, pages1, c10 }));
await press('Control+z');
check('구역 나누기 되돌리기', (await secs()) === sec0 && (await page.evaluate(() => window.__wasm.pageCount)) === pages0, '');
await page.evaluate(() => { const ih = window.__inputHandler; ih.cursor.moveTo({ sectionIndex: 0, paragraphIndex: 0, charOffset: 3 }); ih.updateCaret(); });

// 대조: 표 밖 Ctrl+Enter 는 여전히 쪽 나누기
const pc2 = await paraCount();
const pgB = await page.evaluate(() => window.__wasm.pageCount);
await press('Control+Enter');
check('대조: 표 밖 Ctrl+Enter 쪽 나누기', (await paraCount()) === pc2 + 1 && (await page.evaluate(() => window.__wasm.pageCount)) === pgB + 1, '');

// ── 표 단축키 묶음 (새 3×3 표) ─────────────────────────
const T = await page.evaluate(() => {
  const w = window.__wasm; const ih = window.__inputHandler;
  const n = w.getParagraphCount(0) - 1;
  const r = w.createTable(0, n, w.getParagraphLength(0, n), 3, 3);
  ih.afterEdit?.();
  return { P: r.paraIdx, C: r.controlIdx };
});
const goCell = (cell) => page.evaluate(({ T, cell }) => { const ih = window.__inputHandler; ih.cursor.moveTo({ sectionIndex: 0, paragraphIndex: T.P, charOffset: 0, parentParaIndex: T.P, controlIndex: T.C, cellIndex: cell, cellParaIndex: 0 }); ih.updateCaret(); ih.textarea.focus(); }, { T, cell });
const cellOf = () => page.evaluate(() => window.__inputHandler.getCursorPosition().cellIndex);
const textOf = (cell) => page.evaluate(({ T, cell }) => { const w = window.__wasm; return w.getTextInCell(0, T.P, T.C, cell, 0, 0, w.getCellParagraphLength(0, T.P, T.C, cell, 0)); }, { T, cell });
const boxes = () => page.evaluate((T) => window.__wasm.getTableCellBboxes(0, T.P, T.C).map((b) => ({ i: b.cellIdx, row: b.row, col: b.col, w: Math.round(b.w), h: Math.round(b.h) })), T);
const inSel = () => page.evaluate(() => window.__inputHandler.cursor.isInCellSelectionMode());
const overlayOpen = () => page.evaluate(() => !!document.querySelector('.modal-overlay'));
const activeTab = () => page.evaluate(() => document.querySelector('.modal-overlay .dialog-tab.active')?.dataset.tab ?? null);

await goCell(0);
await press('Alt+ArrowRight'); const mc1 = await cellOf();
await press('Alt+ArrowDown'); const mc2 = await cellOf();
check('표: Alt+방향키 셀 이동', mc1 === 1 && mc2 === 4, JSON.stringify({ mc1, mc2 }));

await goCell(3); await page.keyboard.type('2');
await goCell(4); await page.keyboard.type('5');
await goCell(5);
await press('Control+Shift+h'); const sumH = await textOf(5);
await goCell(8); await press('Control+Shift+v'); const sumV = await textOf(8);
check('표: Ctrl+Shift+H 가로 합계 / Ctrl+Shift+V 세로 합계', sumH.trim() === '7' && sumV.trim() === '7', JSON.stringify({ sumH, sumV }));

await goCell(1); await press('Control+Tab'); const tabT = await textOf(1);
check('표: Ctrl+Tab 셀 안에 탭', tabT === '\t', JSON.stringify(tabT));
await press('Control+z');

const b0 = await boxes();
const w = (bs, i) => bs.find((b) => b.i === i)?.w;
const undoLen = () => page.evaluate(() => window.__inputHandler.history.undoStack.length);
const u0 = await undoLen();
await goCell(4); await press('F5');
for (let i = 0; i < 10; i++) await press('Alt+ArrowRight');
const b1 = await boxes(); const u1 = await undoLen();
check('셀 블록: Option+→ 그 셀만 넓어지고 같은 줄 이웃만 받음(다른 줄 그대로)', w(b1, 4) > w(b0, 4) && w(b1, 5) < w(b0, 5) && [0, 1, 2, 3, 6, 7, 8].every((i) => w(b1, i) === w(b0, i)), JSON.stringify({ b0: b0.map((b) => b.w), b1: b1.map((b) => b.w) }));
check('셀 블록: 이어 누른 크기 키 10번이 되돌리기 1개', u1 - u0 === 1, JSON.stringify({ u0, u1 }));
await press('Escape'); await press('Control+z');
const bU = await boxes();
check('되돌리기 한 번에 연속 조절 전체가 돌아감', bU.every((b, i) => b.w === b0[i].w), JSON.stringify(bU.map((b) => b.w)));
const b2 = await boxes();
await goCell(0); await press('F5'); await press('Meta+ArrowRight');
const b3 = await boxes();
check('셀 블록: ⌘+→ 칸 전체 너비', w(b3, 0) > w(b2, 0) && w(b3, 3) > w(b2, 3) && w(b3, 6) > w(b2, 6), JSON.stringify({ b2: b2.map((b) => b.w), b3: b3.map((b) => b.w) }));
await press('Escape'); await press('Control+z');
// 위아래 두 칸을 고르고 Option+→ : 두 칸이 함께 넓어지고 셋째 줄은 그대로, 선택 넓히기는 한 셀씩
const bm0 = await boxes();
await goCell(1); await press('F5'); await press('F5'); await press('ArrowDown');
for (let i = 0; i < 5; i++) await press('Alt+ArrowRight');
const bm1 = await boxes();
check('셀 블록: 두 칸 선택 Option+→ 두 칸이 함께 넓어짐', w(bm1, 1) > w(bm0, 1) && w(bm1, 4) === w(bm1, 1) && w(bm1, 7) === w(bm0, 7), JSON.stringify({ bm0: bm0.map((b) => b.w), bm1: bm1.map((b) => b.w) }));
await press('ArrowRight');
const selAfter = await page.evaluate(() => window.__inputHandler.cursor.getResolvedCellSelection().cellIndices);
check('셀 블록: 선택 넓히기 한 번에 오른쪽 셀 한 칸만', JSON.stringify(selAfter) === JSON.stringify([1, 2, 4, 5]), JSON.stringify(selAfter));
await press('Escape'); await press('Control+z');
const hh = () => page.evaluate((T) => window.__wasm.getTableCellBboxes(0, T.P, T.C).map((b) => Math.round(b.h)), T);
const h0 = await hh();
await goCell(4); await press('F5'); await press('Alt+ArrowDown'); const h1 = await hh();
check('셀 블록: Option+↓ 첫 번에 그 줄이 바로 높아짐(다른 줄 그대로)', h1[4] > h0[4] && h1[3] === h1[4] && h1[0] === h0[0] && h1[7] === h0[7], JSON.stringify({ h0, h1 }));
await press('Escape'); await press('Control+z');
// 셀 안 Shift+방향키로 셀을 넘어가면 셀 블록이 되고 글자 입력이 막힌 상태로 남지 않는다
await goCell(4); await page.keyboard.type('ab');
await press('Shift+ArrowLeft'); await press('Shift+ArrowLeft'); await press('Shift+ArrowLeft'); await page.waitForTimeout(50);
const cc = await page.evaluate(() => { const c = window.__inputHandler.cursor; return { sel: c.isInCellSelectionMode(), r: c.getSelectedCellRange(), txt: c.hasSelection() }; });
check('셀 안 Shift+← 로 셀을 넘어가면 셀 블록', cc.sel && cc.r && cc.r.startCol === 0 && cc.r.endCol === 1 && cc.r.startRow === 1 && !cc.txt, JSON.stringify(cc));
await press('Escape'); await goCell(4); await press('End'); await press('Backspace'); await press('Backspace');

await goCell(4); await press('F5'); await press('F7');
const rC = await page.evaluate(() => window.__inputHandler.cursor.getSelectedCellRange());
await press('F8');
const rR = await page.evaluate(() => window.__inputHandler.cursor.getSelectedCellRange());
check('셀 블록: F7 칸 전체 / F8 줄 전체', rC.startRow === 0 && rC.endRow === 2 && rC.startCol === 1 && rC.endCol === 1 && rR.startCol === 0 && rR.endCol === 2 && rR.startRow === 1 && rR.endRow === 1, JSON.stringify({ rC, rR }));
// 줄 전체가 선택된 채 W: 줄 너비를 같게 (앞에서 Alt+→ 로 0칸이 넓어진 상태)
await press('w');
const b4 = await boxes();
const r1 = b4.filter((b) => b.row === 1).map((b) => b.w);
check('셀 블록: W 셀 너비를 같게', Math.max(...r1) - Math.min(...r1) <= 1, JSON.stringify(r1));
await press('Escape');

await goCell(4); await press('F5'); await press('p'); const pOpen = await overlayOpen(); await press('Escape');
await goCell(4); await press('F5'); await press('c'); const cTab = await activeTab(); await press('Escape');
check('셀 블록: P 셀 속성 / C 배경 탭', pOpen && cTab === 'background', JSON.stringify({ pOpen, cTab }));

await goCell(4); await press('F5'); await press('Enter');
const editMode = !(await inSel()) && (await cellOf()) === 4;
await press('Shift+F5'); const ext = await page.evaluate(() => window.__inputHandler.cursor.getCellSelectionPhase());
await press('Shift+Escape');
const out = await pos();
check('셀 블록: Enter 편집 모드 / Shift+F5 확장 / Shift+Esc 표 빠져나가기', editMode && ext === 2 && out.parentParaIndex === undefined, JSON.stringify({ editMode, ext, out }));

// 표 개체 선택: P 속성 창, Ctrl+E 지우기
await goCell(0);
await page.evaluate(() => { const ih = window.__inputHandler; ih.cursor.enterTableObjectSelection(); ih.eventBus.emit('table-object-selection-changed', true); });
await press('l'); const lTab = await activeTab(); await press('Escape');
const tables0 = await page.evaluate((T) => { try { window.__wasm.getTableDimensions(0, T.P, T.C); return 1; } catch { return 0; } }, T);
await page.evaluate(() => { const ih = window.__inputHandler; if (!ih.cursor.isInTableObjectSelection()) { ih.cursor.enterTableObjectSelection(); } });
await goCell(0);
await page.evaluate(() => { const ih = window.__inputHandler; ih.cursor.enterTableObjectSelection(); ih.eventBus.emit('table-object-selection-changed', true); });
await press('Control+e');
const tables1 = await page.evaluate((T) => { try { window.__wasm.getTableDimensions(0, T.P, T.C); return 1; } catch { return 0; } }, T);
check('표 선택: L 테두리 탭 / Ctrl+E 표 지우기', lTab === 'border' && tables0 === 1 && tables1 === 0, JSON.stringify({ lTab, tables0, tables1 }));

// 한컴 Ctrl+N,T: 그리드 피커가 아니라 '표 만들기' 창이 바로 뜨고 Enter 로 만든다
await page.evaluate(() => { const ih = window.__inputHandler; const n = window.__wasm.getParagraphCount(0) - 1; ih.cursor.moveTo({ sectionIndex: 0, paragraphIndex: n, charOffset: window.__wasm.getParagraphLength(0, n) }); ih.updateCaret(); ih.textarea.focus(); });
const tc0 = await page.evaluate(() => window.__wasm.getParagraphCount(0));
await press('Control+n'); await press('t'); await page.waitForTimeout(300);
const ntTitle = await page.evaluate(() => document.querySelector('.modal-overlay .dialog-title')?.textContent ?? null);
const ntFocusIn = await page.evaluate(() => !!document.activeElement?.closest('.modal-overlay'));
await press('Enter'); await page.waitForTimeout(300);
const tc1 = await page.evaluate(() => window.__wasm.getParagraphCount(0));
const ntClosed = await page.evaluate(() => !document.querySelector('.modal-overlay'));
check('Ctrl+N,T 표 만들기 창 → Enter 로 표 생성', !!ntTitle && ntFocusIn && ntClosed && tc1 > tc0, JSON.stringify({ ntTitle, ntFocusIn, ntClosed, tc0, tc1 }));

for (const r of results) console.log(r.join(' | '));
console.log('console errors/warnings:', logs.filter((l) => !/font|글꼴|Font/.test(l)).slice(0, 8));
await browser.close();
process.exit(results.every((r) => r[0] === 'PASS') ? 0 : 1);
