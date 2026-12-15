// 표 기능 점검 2 — 표/셀 속성·테두리·배경·여러 셀 크기·머리행 반복·한 줄로 입력·셀 블록 서식·
// 계산식·자릿점·표 뒤집기 등, table-full-check 에서 빠졌던 한컴 표 기능을 대화상자까지 실제로 눌러 본다.
// 결과는 엔진 값(셀/표 속성)과 격자·페이지 오류로 판정한다. 헤드리스라 화면에는 아무것도 뜨지 않는다.
//
// 실행: 개발 서버 준비는 hancom-keys-check.mjs 첫머리와 같다. 그다음
//   node web/tools/table-props-check.mjs
import { page, t, wait, key, typeText, test, fresh, undo, redo, fill, finish } from './table-check-harness.mjs';

// ── 대화상자·속성 도우미 ──
await page.evaluate(() => {
  const w = window.__wasm;
  const ov = () => document.querySelector('.modal-overlay');
  const panel = () => ov().querySelector('.dialog-tab-panel.active') ?? ov();
  Object.assign(window.__t, {
    cp(T, i) { return w.getCellProperties(0, T.P, T.C, i); },
    tp(T) { return w.getTableProperties(0, T.P, T.C); },
    put(T, i, s) { w.insertTextInCell(0, T.P, T.C, i, 0, 0, s); window.__inputHandler.afterEdit?.(); },
    pages() { return w.pageCount; },
    svg(n) { return w.renderPageSvg(n); },
    tab(name) { const b = [...ov().querySelectorAll('.dialog-tab')].find((x) => x.textContent.trim() === name); b.click(); return !!b; },
    check(label, on) { const l = [...panel().querySelectorAll('label')].find((x) => x.textContent.trim() === label); const c = l.querySelector('input'); if (c.checked !== on) c.click(); return c.checked; },
    input(label, v, nth = 0) { const s = [...panel().querySelectorAll('.dialog-label')].filter((x) => x.textContent.trim() === label)[nth]; let n = s.nextElementSibling; while (n && n.tagName !== 'INPUT' && n.tagName !== 'SELECT') n = n.nextElementSibling; if (n.disabled) return 'disabled'; n.value = String(v); n.dispatchEvent(new Event('input', { bubbles: true })); n.dispatchEvent(new Event('change', { bubbles: true })); return n.value; },
    btn(text) { const b = [...panel().querySelectorAll('button')].find((x) => x.textContent.trim() === text || x.getAttribute('title') === text); b.click(); return !!b; },
    selectBy(optText, v) { const s = [...panel().querySelectorAll('select')].find((x) => [...x.options].some((o) => o.text === optText)); s.value = String(v); s.dispatchEvent(new Event('change', { bubbles: true })); return s.value; },
    bold(T, i) { return w.getCellCharPropertiesAt(0, T.P, T.C, i, 0, 1).bold; },
    align(T, i) { return w.getCellParaPropertiesAt(0, T.P, T.C, i, 0).alignment; },
    headerPages(T) { return [...new Set(w.getTableCellBboxes(0, T.P, T.C).filter((b) => b.row === 0).map((b) => b.pageIndex))].length; },
    tablePages(T) { return [...new Set(w.getTableCellBboxes(0, T.P, T.C).map((b) => b.pageIndex))].length; },
    lineType(n) { const el = panel().querySelector(`.tcp-line-type-item[data-line-type="${n}"]`); el.click(); return !!el; },
    setTp(T, v) { w.setTableProperties(0, T.P, T.C, v); window.__inputHandler.afterEdit?.(); },
    selectNth(n, v) { const s = panel().querySelectorAll('select')[n]; s.value = String(v); s.dispatchEvent(new Event('change', { bubbles: true })); return s.value; },
    color(n, v) { const c = [...panel().querySelectorAll('input[type=color]')][n]; c.value = v; c.dispatchEvent(new Event('input', { bubbles: true })); c.dispatchEvent(new Event('change', { bubbles: true })); return c.value; },
    radio(label, nth = 0) { const l = [...panel().querySelectorAll('label')].filter((x) => x.textContent.trim() === label)[nth]; l.querySelector('input').click(); return true; },
    ok() { [...ov().querySelectorAll('button')].find((b) => b.textContent.trim() === '확인').click(); },
    open() { return !!ov(); },
  });
});
const block = async (T, r0, c0, r1, c1) => { // (r0,c0)~(r1,c1) 셀 블록
  await t('go', T, await t('idx', T, r0, c0)); await key('F5');
  if (r1 > r0 || c1 > c0) { await key('F5'); await key('ArrowRight', c1 - c0); await key('ArrowDown', r1 - r0); }
  return t('range');
};
const cells = async (T, r0, c0, r1, c1) => (await t('snap', T)).cells.filter((c) => c.r >= r0 && c.r <= r1 && c.c >= c0 && c.c <= c1);
const props = async (T, list) => Promise.all(list.map((c) => t('cp', T, c.i)));
const dialogOk = async () => { await t('ok'); await wait(300); };

// ── 1. 여러 셀 크기 ──
await test('여러 셀 크기', '2×2 블록 ⌥⇧→(한컴 Shift): 고른 두 줄만 블록 오른쪽 경계가 움직임(옆 칸이 받아 줌), 아래 줄·표 폭 그대로', async () => {
  const T = await fresh(3, 4); const s0 = await t('snap', T);
  const edges = (s, r) => { let x = 0; return s.cells.filter((c) => c.r === r).sort((a, b) => a.c - b.c).map((c) => (x += c.w)); };
  const B = edges(s0, 0)[1]; const W0 = edges(s0, 0).at(-1);
  await block(T, 0, 0, 1, 1); await key('Alt+Shift+ArrowRight', 3); await wait(200);
  const s = await t('snap', T); const e = [0, 1, 2].map((r) => edges(s, r)); const near = (arr, v) => arr.some((x) => Math.abs(x - v) < 3);
  const moved = e[0].find((x) => x > B + 3 && x < B + 3000);
  const ok = moved && near(e[1], moved) && !near(e[0], B) && !near(e[1], B) && near(e[2], B) && e.every((a) => Math.abs(a.at(-1) - W0) < 3);
  return { ok: !!ok && (await t('grid', T)) === 'ok', detail: JSON.stringify({ B, W0, e, grid: await t('grid', T) }) };
});
await test('여러 셀 크기', '2×2 블록 ⌥↓: 블록 아래 경계 줄이 높아짐, ⌘Z 한 번에 원래대로', async () => {
  const T = await fresh(4, 3); const k0 = await t('key', T); const h0 = [];
  for (const r of [0, 1, 2]) h0.push(await t('rowH', T, r));
  await block(T, 0, 0, 1, 1); await key('Alt+ArrowDown', 3); await wait(200);
  const h = []; for (const r of [0, 1, 2]) h.push(await t('rowH', T, r));
  await key('Escape'); await undo(); const k2 = await t('key', T);
  return { ok: h[1] > h0[1] && Math.abs(h[0] - h0[0]) < 1 && k2 === k0, detail: JSON.stringify({ h0, h, undo: k2 === k0 }) };
});
await test('여러 셀 크기', '2×2 블록 ⌘→: 고른 칸이 넓어지고 표 전체가 커짐', async () => {
  const T = await fresh(3, 4); const s0 = await t('snap', T); const W0 = s0.cells.filter((c) => c.r === 0).reduce((a, c) => a + c.w, 0);
  await block(T, 0, 0, 1, 1); await key('Meta+ArrowRight', 2); await wait(200);
  const s = await t('snap', T); const W = s.cells.filter((c) => c.r === 0).reduce((a, c) => a + c.w, 0);
  return { ok: W > W0 && (await t('grid', T)) === 'ok', detail: JSON.stringify({ W0, W, row0: s.cells.filter((c) => c.r === 0).map((c) => c.w) }) };
});
await test('여러 셀 크기', '2×2 블록 → 셀 속성(P) 너비·높이 → 그 칸 전체 너비·그 줄 전체 높이(한컴 도움말), 격자 정상', async () => {
  const T = await fresh(3, 3); await block(T, 0, 0, 1, 1); await key('p'); await wait(400);
  await t('tab', '셀'); await t('check', '셀 크기 적용', true); await t('input', '너비', 30); await t('input', '높이', 15); await dialogOk();
  const want = Math.round(30 * 7200 / 25.4); const wantH = Math.round(15 * 7200 / 25.4);
  const colCells = await cells(T, 0, 0, 2, 1); const rowCells = await cells(T, 0, 0, 1, 2);
  const ws = colCells.map((c) => c.w); const hs = rowCells.map((c) => c.h); const g = await t('grid', T);
  return { ok: ws.every((x) => Math.abs(x - want) < 30) && hs.every((x) => Math.abs(x - wantH) < 30) && g === 'ok', detail: JSON.stringify({ want, ws, wantH, hs, grid: g }) };
});

// ── 2. 테두리 ──
await test('테두리', 'L(각 셀마다): 2×2 블록에 파선·0.4mm·빨강 → 고른 셀 4면 모두 바뀜, 밖 셀은 그대로', async () => {
  const T = await fresh(3, 3); const outside0 = await t('cp', T, await t('idx', T, 2, 2));
  await block(T, 0, 0, 1, 1); await key('l'); await wait(400);
  await t('lineType', 2); await t('selectBy', '5.0mm', 6); await t('color', 0, '#ff0000'); await t('btn', '모두'); await dialogOk();
  const ps = await props(T, await cells(T, 0, 0, 1, 1));
  const sides = ps.flatMap((p) => [p.borderLeft, p.borderRight, p.borderTop, p.borderBottom]);
  const good = sides.every((b) => b && b.type === 2 && b.width === 6 && /ff0000/i.test(b.color));
  const outside = await t('cp', T, await t('idx', T, 2, 2));
  return { ok: good && JSON.stringify(outside.borderBottom) === JSON.stringify(outside0.borderBottom), detail: JSON.stringify(sides.slice(0, 4)) };
});
await test('테두리', 'B(하나로): 2×2 블록 바깥쪽만 이중 실선(고유색) → 화면에 바깥 둘레만, 안쪽 선은 그대로', async () => {
  const T = await fresh(3, 3); await block(T, 0, 0, 1, 1); await key('b'); await wait(400);
  await t('lineType', 8); await t('color', 0, '#12ab34'); await t('btn', '바깥쪽'); await dialogOk(); await key('Escape');
  const r = await page.evaluate((T) => { const w = window.__wasm; const svg = w.renderPageSvg(0); const ls = (svg.match(/<line[^>]*12ab34[^>]*>/gi) || []).map((x) => x.match(/x1="([\d.]+)" y1="([\d.]+)" x2="([\d.]+)" y2="([\d.]+)"/).slice(1).map(Number));
    const b = w.getTableCellBboxes(0, T.P, T.C); const c01 = b.find((x) => x.row === 0 && x.col === 1); const c10 = b.find((x) => x.row === 1 && x.col === 0);
    const innerV = ls.filter((l) => Math.abs(l[0] - c01.x) < 2 && Math.abs(l[2] - c01.x) < 2).length; const innerH = ls.filter((l) => Math.abs(l[1] - c10.y) < 2 && Math.abs(l[3] - c10.y) < 2).length;
    return { n: ls.length, innerV, innerH }; }, T);
  return { ok: r.n >= 8 && r.innerV === 0 && r.innerH === 0, detail: JSON.stringify(r) };
});
for (const [btn, want] of [['바깥쪽', { a: [2, 1, 2, 1], d: [1, 2, 1, 2] }], ['안쪽', { a: [1, 2, 1, 2], d: [2, 1, 2, 1] }]]) {
  await test('테두리', `L(각 셀마다) ${btn}: 2×2 블록 파선 → ${btn === '바깥쪽' ? '블록 둘레만' : '블록 안쪽 선만'} 바뀜`, async () => {
    const T = await fresh(3, 3); await block(T, 0, 0, 1, 1); await key('l'); await wait(400);
    await t('lineType', 2); await t('btn', btn); await dialogOk(); await key('Escape');
    const g = async (r, c) => { const p = await t('cp', T, await t('idx', T, r, c)); return [p.borderLeft.type, p.borderRight.type, p.borderTop.type, p.borderBottom.type]; };
    const a = await g(0, 0); const d = await g(1, 1);
    return { ok: JSON.stringify(a) === JSON.stringify(want.a) && JSON.stringify(d) === JSON.stringify(want.d), detail: JSON.stringify({ a, d }) };
  });
}
await test('테두리', '테두리 굵기만 바꾸기(1.0mm) → 고른 셀 굵기 바뀌고 ⌘Z 로 원래대로', async () => {
  const T = await fresh(3, 3); const k0 = JSON.stringify(await t('cp', T, 0));
  await block(T, 0, 0, 0, 1); await key('l'); await wait(400);
  await t('lineType', 1); await t('selectBy', '5.0mm', 10); await t('btn', '모두'); await dialogOk();
  const p = await t('cp', T, 0); await key('Escape'); await undo(); const k2 = JSON.stringify(await t('cp', T, 0));
  return { ok: p.borderTop.width === 10 && k2 === k0, detail: JSON.stringify({ top: p.borderTop, undo: k2 === k0 }) };
});
await test('테두리', '셀 배경색(C) → 고른 셀 모두 그 색', async () => {
  const T = await fresh(3, 3); await block(T, 0, 0, 1, 1); await key('c'); await wait(400);
  const radios = await page.evaluate(() => [...document.querySelectorAll('.modal-overlay .dialog-tab-panel.active label')].map((l) => l.textContent.trim()));
  const lbl = radios.find((x) => /색/.test(x) && !/없음/.test(x));
  if (lbl) await t('radio', lbl);
  await t('color', 0, '#00ff00'); await dialogOk();
  const ps = await props(T, await cells(T, 0, 0, 1, 1));
  return { ok: ps.every((p) => p.fillType === 'solid' && /00ff00/i.test(p.fillColor)), detail: JSON.stringify({ radios, fills: ps.map((p) => p.fillType + p.fillColor) }) };
});
await test('테두리', '대각선(↘) 넣기 → 고른 셀에 대각선', async () => {
  const T = await fresh(3, 3); await block(T, 0, 0, 0, 1); await key('l'); await wait(400);
  await t('tab', '대각선'); await t('btn', '단순 대각선'); await dialogOk();
  const ps = await props(T, await cells(T, 0, 0, 0, 1));
  return { ok: ps.every((p) => (p.diagonalSlash ?? 0) > 0 || (p.diagonalBackSlash ?? 0) > 0), detail: JSON.stringify(ps.map((p) => [p.diagonalLine, p.diagonalSlash, p.diagonalBackSlash])) };
});
await test('테두리', '테두리·배경 바꾼 표를 hwp·hwpx 로 저장 → 다시 열어도 그대로', async () => {
  const T = await fresh(3, 3); await block(T, 0, 0, 1, 1); await key('l'); await wait(400);
  await t('lineType', 3); await t('selectBy', '5.0mm', 7); await t('btn', '모두'); await dialogOk();
  await key('Escape');
  const before = JSON.stringify((await props(T, await cells(T, 0, 0, 2, 2))).map((p) => [p.borderLeft, p.borderRight, p.borderTop, p.borderBottom].map((b) => b.type + '/' + b.width)));
  const out = [];
  for (const fmt of ['hwp', 'hwpx']) {
    const job = page.evaluate((fmt) => window.__t.reopen(fmt).then(() => 'ok', (e) => 'ERR ' + e.message), fmt);
    let done = null; job.then((r) => { done = r; });
    for (let k = 0; k < 80 && done === null; k++) { if (await t('dialog')) await page.keyboard.press('Escape'); await wait(100); }
    await wait(600);
    const after = JSON.stringify((await props(T, await cells(T, 0, 0, 2, 2))).map((p) => [p.borderLeft, p.borderRight, p.borderTop, p.borderBottom].map((b) => b.type + '/' + b.width)));
    out.push(done === 'ok' && after === before);
  }
  return { ok: out.every(Boolean), detail: JSON.stringify(out) };
});

// ── 3. 머리행 반복·쪽 나눔 ──
await test('머리행', '첫 줄 제목 셀 + 제목 줄 자동 반복 → 다음 쪽 첫 줄에 제목 다시 나옴', async () => {
  const T = await fresh(90, 2); await t('put', T, 0, '머리A'); await t('put', T, 1, '머리B');
  for (let r = 1; r < 90; r++) await t('put', T, r * 2, `줄${r}`);
  await t('setTp', T, { pageBreak: 1 });
  await block(T, 0, 0, 0, 1); await key('p'); await wait(400);
  await t('tab', '셀'); await t('check', '제목 셀', true); await t('tab', '표'); await t('check', '제목 줄 자동 반복', true); await dialogOk();
  await key('Escape'); await wait(300);
  const hp = await props(T, await cells(T, 0, 0, 0, 1)); const tp = await t('tp', T); const tpg = await t('tablePages', T); const hpg = await t('headerPages', T);
  return { ok: hp.every((p) => p.isHeader) && tp.repeatHeader && tpg > 1 && hpg === tpg, detail: JSON.stringify({ isHeader: hp.map((p) => p.isHeader), repeat: tp.repeatHeader, tablePages: tpg, headerOnPages: hpg }) };
});
await test('머리행', '제목 줄 반복 끄면 다음 쪽에 제목 없음', async () => {
  const T = await fresh(90, 2); await t('put', T, 0, '머리A');
  for (let r = 1; r < 90; r++) await t('put', T, r * 2, `줄${r}`);
  await t('setTp', T, { pageBreak: 1 });
  await block(T, 0, 0, 0, 1); await key('p'); await wait(400);
  await t('tab', '셀'); await t('check', '제목 셀', true); await t('tab', '표'); await t('check', '제목 줄 자동 반복', false); await dialogOk();
  await key('Escape'); await wait(300); const tpg = await t('tablePages', T); const hpg = await t('headerPages', T);
  return { ok: tpg > 1 && hpg === 1, detail: JSON.stringify({ tablePages: tpg, headerOnPages: hpg }) };
});
await test('머리행', '쪽 경계에서 나누지 않음 → 표가 한 쪽에 통째로', async () => {
  const T = await fresh(10, 2); for (let r = 0; r < 10; r++) await t('put', T, r * 2, `가${r}`);
  await t('go', T, 0); await t('run', 'table:cell-props'); await wait(400); await t('tab', '표');
  const v = await page.evaluate(() => { const s = document.querySelector('.modal-overlay .dialog-tab-panel.active select'); s.value = '0'; s.dispatchEvent(new Event('change', { bubbles: true })); return s.value; });
  await dialogOk(); const tp = await t('tp', T);
  return { ok: tp.pageBreak === 0, detail: JSON.stringify({ v, pageBreak: tp.pageBreak }) };
});

// ── 4. 한 줄로 입력·셀 속성 ──
await test('셀 속성', '한 줄로 입력: 긴 글을 넣어도 줄 높이가 그대로(글자를 줄여 한 줄)', async () => {
  const T = await fresh(2, 3); const h0 = await t('rowH', T, 0);
  await t('go', T, 0); await key('F5'); await key('p'); await wait(400); await t('tab', '셀');
  const on = await t('check', '한 줄로 입력(S)', true); await dialogOk(); await key('Escape');
  await t('go', T, 0); await typeText('한 줄로 입력 시험용 아주 긴 글입니다 계속 계속 이어지는 글'); await key('Escape'); await wait(200);
  const h1 = await t('rowH', T, 0); const lw = (await t('cp', T, 0)).lineWrap;
  await t('go', T, 3); await typeText('한 줄로 입력 시험용 아주 긴 글입니다 계속 계속 이어지는 글'); await key('Escape'); await wait(200);
  const h2 = await t('rowH', T, 1);
  return { ok: on && lw === 1 && Math.abs(h1 - h0) < 1 && h2 > h0 + 1, detail: JSON.stringify({ on, lineWrap: lw, h0, singleLineRow: h1, normalRow: h2 }) };
});
await test('셀 속성', '한 줄로 입력을 여러 셀에 한 번에 → 고른 셀 모두 적용', async () => {
  const T = await fresh(3, 3); await block(T, 0, 0, 1, 1); await key('p'); await wait(400); await t('tab', '셀');
  await t('check', '한 줄로 입력(S)', true); await dialogOk();
  const ps = await props(T, await cells(T, 0, 0, 1, 1));
  return { ok: ps.every((p) => p.lineWrap === 1), detail: JSON.stringify(ps.map((p) => p.lineWrap)) };
});
await test('셀 속성', '세로 정렬(아래쪽)·안 여백을 여러 셀에 한 번에 → 고른 셀 모두', async () => {
  const T = await fresh(3, 3); await block(T, 0, 0, 1, 1); await key('p'); await wait(400); await t('tab', '셀');
  await t('btn', '아래쪽'); await t('check', '안 여백 지정', true); await t('input', '왼쪽', 3); await dialogOk();
  const ps = await props(T, await cells(T, 0, 0, 1, 1));
  const want = Math.round(3 * 7200 / 25.4);
  return { ok: ps.every((p) => p.verticalAlign === 2 && Math.abs(p.paddingLeft - want) < 20), detail: JSON.stringify(ps.map((p) => [p.verticalAlign, p.paddingLeft])) };
});
await test('셀 속성', '제목 셀을 여러 셀에 한 번에 → 고른 셀 모두', async () => {
  const T = await fresh(3, 3); await block(T, 0, 0, 0, 2); await key('p'); await wait(400); await t('tab', '셀');
  await t('check', '제목 셀', true); await dialogOk();
  const ps = await props(T, await cells(T, 0, 0, 0, 2));
  return { ok: ps.every((p) => p.isHeader), detail: JSON.stringify(ps.map((p) => p.isHeader)) };
});
await test('셀 속성', '세로쓰기 → 셀 글 방향 세로', async () => {
  const T = await fresh(); await t('go', T, 0); await key('F5'); await key('p'); await wait(400); await t('tab', '셀');
  await t('btn', '세로쓰기'); await dialogOk(); const p = await t('cp', T, 0);
  return { ok: p.textDirection === 1, detail: 'textDirection=' + p.textDirection };
});
await test('셀 속성', '셀 보호 → 그 셀에 글이 안 들어감', async () => {
  const T = await fresh(); await t('go', T, 0); await key('F5'); await key('p'); await wait(400); await t('tab', '셀');
  await t('check', '셀 보호', true); await dialogOk(); await key('Escape');
  await t('go', T, 1); await key('Shift+Tab'); await typeText('막힘'); await key('Escape');
  await t('go', T, 3); await key('ArrowUp'); await typeText('막힘'); await key('Escape');
  const txt = await t('text', T, 0); const p = await t('cp', T, 0);
  return { ok: p.cellProtect === true && txt === '', detail: JSON.stringify({ protect: p.cellProtect, txt }) };
});
await test('표 속성', '글자처럼 취급 켜기·바깥 여백 → 표 속성에 반영, ⌘Z 원래대로', async () => {
  const T = await fresh(); const tp0 = await t('tp', T);
  await t('go', T, 0); await t('run', 'table:cell-props'); await wait(400); await t('tab', '기본');
  await t('check', '글자처럼 취급', !tp0.treatAsChar); await t('tab', '여백/캡션'); await t('input', '왼쪽', 5); await dialogOk();
  const tp = await t('tp', T); await undo(); const tp2 = await t('tp', T);
  return { ok: tp.treatAsChar === !tp0.treatAsChar && tp.outerLeft !== tp0.outerLeft && tp2.treatAsChar === tp0.treatAsChar, detail: JSON.stringify({ before: [tp0.treatAsChar, tp0.outerLeft], after: [tp.treatAsChar, tp.outerLeft], undo: [tp2.treatAsChar, tp2.outerLeft] }) };
});

// ── 5. 셀 블록 서식 ──
await test('블록 서식', 'F5 블록에서 ⌘B → 고른 셀 글 모두 진하게, 밖 셀은 그대로', async () => {
  const T = await fresh(); await fill(T); await block(T, 0, 0, 1, 1); await key('Meta+b'); await wait(200); await key('Escape');
  const bold = []; for (const i of [0, 1, 3, 4, 8]) bold.push(await t('bold', T, i));
  return { ok: bold.slice(0, 4).every((b) => b === true) && bold[4] === false, detail: JSON.stringify(bold) };
});
await test('블록 서식', 'F5 블록에서 가운데 정렬 → 고른 셀 문단 모두 가운데', async () => {
  const T = await fresh(); await fill(T); await block(T, 0, 0, 1, 1); await key('Meta+Shift+c'); await wait(200); await key('Escape');
  const al = []; for (const i of [0, 1, 3, 4, 8]) al.push(await t('align', T, i));
  return { ok: al.slice(0, 4).every((a) => a === 'center') && al[4] !== 'center', detail: JSON.stringify(al) };
});

// ── 6. 계산·숫자 ──
await test('계산', 'Ctrl+Shift+J 평균 / Ctrl+Shift+K 곱', async () => {
  const T = await fresh(2, 4); for (const [i, v] of [[0, '2'], [1, '3'], [2, '4']]) await t('put', T, i, v);
  await t('go', T, 3); await key('Control+Shift+j'); await wait(300); const avg = await t('text', T, 3);
  for (const [i, v] of [[4, '2'], [5, '3'], [6, '4']]) await t('put', T, i, v);
  await t('go', T, 7); await key('Control+Shift+k'); await wait(300); const prod = await t('text', T, 7);
  return { ok: avg === '3' && prod === '24', detail: JSON.stringify({ avg, prod }) };
});
await test('계산', '블록 계산식 창(table:block-formula) 열림', async () => {
  const T = await fresh(); await t('go', T, 0); await t('run', 'table:block-formula'); await wait(300); const d = await t('dialog'); await key('Escape');
  return { ok: !!d, detail: 'dialog=' + d };
});
await test('숫자', '자릿점 넣기(1234567 → 1,234,567), 다시 하면 빼기, ⌘Z', async () => {
  const T = await fresh(); await t('put', T, 0, '1234567'); await t('go', T, 0); await t('run', 'table:thousand-sep'); await wait(200);
  const a = await t('text', T, 0); await t('run', 'table:thousand-sep'); await wait(200); const b = await t('text', T, 0); await undo(); const c = await t('text', T, 0);
  return { ok: a === '1,234,567' && b === '1234567' && c === '1,234,567', detail: JSON.stringify({ a, b, c }) };
});
await test('숫자', '자릿점 넣기를 셀 블록 전체에 → 고른 셀 모두', async () => {
  const T = await fresh(); for (const [i, v] of [[0, '1000'], [1, '25000'], [3, '9999999']]) await t('put', T, i, v);
  await block(T, 0, 0, 1, 1); await t('run', 'table:thousand-sep'); await wait(200);
  const v = [await t('text', T, 0), await t('text', T, 1), await t('text', T, 3)];
  return { ok: v.join('|') === '1,000|25,000|9,999,999', detail: JSON.stringify(v) };
});
await test('숫자', '소수점 자리 늘리기/줄이기', async () => {
  const T = await fresh(); await t('put', T, 0, '12.5'); await t('go', T, 0); await t('run', 'table:decimal-add'); await wait(200);
  const a = await t('text', T, 0); await t('run', 'table:decimal-remove'); await wait(200); const b = await t('text', T, 0);
  return { ok: a === '12.50' && b === '12.5', detail: JSON.stringify({ a, b }) };
});

// ── 7. 표 뒤집기 ──
await test('뒤집기', '2×3 블록 뒤집어 복사 → 다른 곳에 뒤집어 붙이기(행↔열)', async () => {
  const T = await fresh(4, 4); await fill(T); await block(T, 0, 0, 1, 2); await t('run', 'table:transpose-copy'); await wait(200); await key('Escape');
  await t('go', T, await t('idx', T, 1, 1)); await key('F5'); await t('run', 'table:transpose-paste'); await wait(400);
  const s = await t('snap', T); const g = (r, c) => s.cells.find((x) => x.r === r && x.c === c)?.t;
  const got = [g(1, 1), g(1, 2), g(2, 1), g(2, 2), g(3, 1), g(3, 2)].join(',');
  return { ok: got === 'A1,A2,B1,B2,C1,C2' && (await t('grid', T)) === 'ok', detail: got + ' dialog=' + (await t('dialog')) };
});


// ── 8. 한컴 도움말 단축키 ──
await test('단축키', 'Alt+→ 다음 셀 / Alt+← 이전 셀 (셀 안 편집 중, 도움말 "표의 편집")', async () => {
  const T = await fresh(); await t('go', T, 4); await key('Alt+ArrowRight'); const a = (await t('pos')).cellIndex; await key('Alt+ArrowLeft'); const b = (await t('pos')).cellIndex;
  return { ok: a === 5 && b === 4, detail: JSON.stringify({ afterRight: a, afterLeft: b, mode: await t('mode') }) };
});
await test('단축키', 'Ctrl+Alt+→ 셀 안에서 바로 셀 크기 조절(도움말 "셀 블록")', async () => {
  const T = await fresh(); const w0 = (await t('snap', T)).cells[4].w; await t('go', T, 4); await key('Control+Alt+ArrowRight', 2); await wait(200);
  const w1 = (await t('snap', T)).cells[4].w; return { ok: w1 > w0, detail: JSON.stringify({ w0, w1, mode: await t('mode') }) };
});
await test('단축키', 'Ctrl+Tab → 셀 안에 탭 넣기', async () => {
  const T = await fresh(); await t('go', T, 0); await typeText('가'); await key('Control+Tab'); await typeText('나'); await key('Escape');
  const v = await t('text', T, 0); return { ok: v === '가\t나' && (await t('pos')).cellIndex === 0, detail: JSON.stringify(v) };
});
await test('단축키', 'F5 → F3 → 방향키로 블록 넓히기', async () => {
  const T = await fresh(); await t('go', T, 0); await key('F5'); await key('F3'); await key('ArrowRight'); await key('ArrowDown');
  return { ok: (await t('range')) === '{"startRow":0,"startCol":0,"endRow":1,"endCol":1}', detail: await t('range') };
});
await test('단축키', 'Shift+F5 → 방향키로 블록 넓히기', async () => {
  const T = await fresh(); await t('go', T, 0); await key('Shift+F5'); await key('ArrowRight'); await key('ArrowDown');
  return { ok: (await t('range')) === '{"startRow":0,"startCol":0,"endRow":1,"endCol":1}', detail: await t('range') + ' mode=' + (await t('mode')) };
});
for (const [k, name, want] of [['s', '합계', '9'], ['a', '평균', '3'], ['p', '곱', '24']]) {
  await test('단축키', `블록 ${name} Ctrl+Shift+${k.toUpperCase()} (빈 칸까지 블록) → 오른쪽 빈 셀에 결과`, async () => {
    const T = await fresh(2, 4); for (const [i, v] of [[0, '2'], [1, '3'], [2, '4']]) await t('put', T, i, v);
    await block(T, 0, 0, 0, 3); await key(`Control+Shift+${k}`); await wait(300); await key('Escape');
    const v = await t('text', T, 3); return { ok: v === want, detail: JSON.stringify({ v, dialog: await t('dialog') }) };
  });
}
await test('단축키', 'Ctrl+N,A 표 나누기 / Ctrl+N,Z 표 붙이기', async () => {
  const T = await fresh(4, 2); const n0 = await t('tables'); await t('go', T, 4); await key('Control+n'); await key('a'); await wait(300); const n1 = await t('tables');
  await t('go', T, 0); await key('Control+n'); await key('z'); await wait(300); const n2 = await t('tables');
  return { ok: n1 === n0 + 1 && n2 === n0, detail: JSON.stringify({ n0, n1, n2 }) };
});
await test('단축키', 'Ctrl+N,F 계산식 창', async () => {
  const T = await fresh(); await t('go', T, 0); await key('Control+n'); await key('f'); await wait(300); const d = await t('dialog'); await key('Escape');
  return { ok: !!d, detail: 'dialog=' + d };
});

await test('표 만들기', '표 만들기 창으로 만든 표 → 쪽 경계에서 셀 단위로 나눔(한컴 기본, 긴 표가 잘리지 않음)', async () => {
  await fresh(1, 1); const n0 = await t('tables');
  await page.evaluate(() => window.__inputHandler.dispatcher.dispatch('table:create', { form: true })); await wait(400);
  await page.evaluate(() => [...document.querySelectorAll('.dialog-btn-primary')].filter((b) => b.offsetParent).at(-1).click()); await wait(400); await key('Escape');
  const r = await page.evaluate(() => { const w = window.__wasm; const out = []; for (let p = 0; p < w.getParagraphCount(0); p++) for (let c = 0; c < 8; c++) { try { out.push(w.getTableProperties(0, p, c).pageBreak); } catch {} } return out; });
  return { ok: r.length === n0 + 1 && r.at(-1) === 1, detail: JSON.stringify({ n0, pageBreaks: r.slice(-3) }) };
});
await finish();
