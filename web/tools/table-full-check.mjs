// 표 기능 전체 점검 — 만들기·셀 이동/입력·셀 블록(F5/F7/F8/Shift·⌥·⌘ 방향키)·크기·줄/칸 추가·지우기·
// 합치기/나누기·표 나누기/붙이기·캡션·지우기·속성 창·계산·연속 되돌리기·hwp/hwpx 저장 후 다시 열기.
// 항목마다 새 표를 만들어 서로 영향이 없게 하고, 엔진 격자(줄마다 칸 경계 일치·빈틈/겹침 없음)와
// 페이지 오류도 함께 본다. 헤드리스라 사용자 화면에는 아무것도 뜨지 않는다.
//
// 실행: 개발 서버 준비는 hancom-keys-check.mjs 첫머리와 같다. 그다음
//   node web/tools/table-full-check.mjs
import { page, t, wait, key, typeText, test, fresh, undo, redo, fill, finish } from './table-check-harness.mjs';

// ── 1. 만들기 ──
await test('만들기', 'Ctrl+N,T 창 → Enter 로 표 생성, 커서가 첫 셀', async () => {
  const n0 = await t('tables');
  await page.evaluate(() => { const ih = window.__inputHandler; const n = window.__wasm.getParagraphCount(0) - 1; ih.cursor.moveTo({ sectionIndex: 0, paragraphIndex: n, charOffset: window.__wasm.getParagraphLength(0, n) }); ih.updateCaret(); ih.textarea.focus(); });
  await key('Control+n'); await key('t'); await wait(300);
  const title = await t('dialog'); await key('Enter'); await wait(300);
  const n1 = await t('tables'); const mode = await t('mode');
  return { ok: !!title && n1 === n0 + 1 && mode === 'cell', detail: JSON.stringify({ title, n0, n1, mode }) };
});

// ── 2. 셀 안 이동·입력 ──
await test('이동', 'Tab/Shift+Tab 으로 다음·이전 셀', async () => {
  const T = await fresh(); await t('go', T, await t('idx', T, 0, 0));
  await key('Tab'); const a = (await t('pos')).cellIndex; await key('Tab'); const b = (await t('pos')).cellIndex; await key('Shift+Tab'); const c = (await t('pos')).cellIndex;
  const i01 = await t('idx', T, 0, 1), i02 = await t('idx', T, 0, 2);
  return { ok: a === i01 && b === i02 && c === i01, detail: JSON.stringify({ a, b, c, i01, i02 }) };
});
await test('이동', '마지막 셀에서 Tab → 줄 하나 추가(한컴)', async () => {
  const T = await fresh(2, 2); await t('go', T, await t('idx', T, 1, 1));
  await key('Tab'); await wait(200); const s = await t('snap', T);
  return { ok: s.rows === 3 && (await t('grid', T)) === 'ok', detail: `rows=${s.rows}` };
});
await test('이동', '방향키로 셀 경계 넘어 이동(↓ → 아래 셀, → 끝에서 오른쪽 셀)', async () => {
  const T = await fresh(); await t('go', T, await t('idx', T, 0, 0));
  await key('ArrowDown'); const a = (await t('pos')).cellIndex; await key('ArrowRight'); const b = (await t('pos')).cellIndex;
  return { ok: a === await t('idx', T, 1, 0) && b === await t('idx', T, 1, 1), detail: JSON.stringify({ a, b }) };
});
await test('입력', '셀에 글 입력·줄바꿈 → 높이 늘고, 지우면 원래 높이', async () => {
  const T = await fresh(); await t('go', T, await t('idx', T, 1, 1));
  const h0 = await t('rowH', T, 1); for (let i = 0; i < 3; i++) { await typeText('가나다라'); await key('Enter'); }
  const h1 = await t('rowH', T, 1); await key('Backspace', 20); await wait(250); const h2 = await t('rowH', T, 1);
  const s = await t('snap', T);
  return { ok: h1 > h0 + 15 && Math.abs(h2 - h0) < 1 && s.cells.every((c) => c.t === '') , detail: JSON.stringify({ h0, h1, h2 }) };
});
await test('입력', '긴 글 자동 줄바꿈 → 높이 늘고, 지우면 원래 높이', async () => {
  const T = await fresh(); await t('go', T, await t('idx', T, 0, 0));
  const h0 = await t('rowH', T, 0); await typeText('표 안에 긴 글을 넣으면 자동으로 줄이 바뀌어야 한다 '.repeat(3));
  const h1 = await t('rowH', T, 0); await key('Meta+a'); await key('Backspace'); await wait(250); const h2 = await t('rowH', T, 0);
  return { ok: h1 > h0 + 15 && Math.abs(h2 - h0) < 1 && (await t('text', T, await t('idx', T, 0, 0))) === '', detail: JSON.stringify({ h0, h1, h2 }) };
});
await test('입력', '셀 맨 앞 Backspace·맨 끝 Delete 는 표 구조를 바꾸지 않음', async () => {
  const T = await fresh(); const k0 = await fill(T);
  await t('go', T, await t('idx', T, 1, 1), 0); await key('Backspace'); await t('go', T, await t('idx', T, 1, 1), 2); await key('Delete');
  const k1 = await t('key', T); return { ok: k0 === k1, detail: k0 === k1 ? '' : k1.slice(0, 160) };
});
await test('입력', '⌘A 는 셀 안 글만 선택(지우면 그 셀만 빔)', async () => {
  const T = await fresh(); await fill(T); await t('go', T, await t('idx', T, 1, 1), 1);
  await key('Meta+a'); await key('Backspace'); await wait(200); const s = await t('snap', T);
  const empty = s.cells.filter((c) => c.t === '').map((c) => `${c.r}${c.c}`);
  return { ok: empty.join() === '11' && (await t('exists', T)), detail: JSON.stringify(empty) };
});
await test('입력', '입력 후 ⌘Z → 글 사라짐, ⌘⇧Z → 다시', async () => {
  const T = await fresh(); const i = await t('idx', T, 0, 1); await t('go', T, i); await typeText('되돌리기');
  const a = await t('text', T, i); await key('Escape'); await undo(); const b = await t('text', T, i); await redo(); const c = await t('text', T, i);
  return { ok: a === '되돌리기' && b === '' && c === '되돌리기', detail: JSON.stringify({ a, b, c }) };
});

// ── 3. 셀 블록(F5) ──
await test('셀 블록', 'F5 한 번: 그 셀 블록, 방향키로 블록 이동, 주소 표시', async () => {
  const T = await fresh(); await t('go', T, await t('idx', T, 0, 0)); await key('F5');
  const r0 = await t('range'); const a0 = await t('addr'); await key('ArrowRight'); await key('ArrowDown'); const r1 = await t('range'); const a1 = await t('addr');
  return { ok: (await t('mode')) === 'block' && r0.includes('"startRow":0,"startCol":0,"endRow":0,"endCol":0') && r1.includes('"startRow":1,"startCol":1,"endRow":1,"endCol":1') && a0 === 'A1' && a1 === 'B2', detail: JSON.stringify({ r0, r1, a0, a1 }) };
});
await test('셀 블록', 'F5 두 번: 방향키로 블록 넓히기', async () => {
  const T = await fresh(); await t('go', T, await t('idx', T, 0, 0)); await key('F5'); await key('F5'); await key('ArrowRight'); await key('ArrowDown');
  const r = await t('range'); return { ok: r.includes('"startRow":0,"startCol":0,"endRow":1,"endCol":1') && (await t('addr')) === 'A1:B2', detail: r + ' ' + await t('addr') };
});
await test('셀 블록', 'F5 세 번: 표 전체', async () => {
  const T = await fresh(); await t('go', T, await t('idx', T, 1, 1)); await key('F5', 3);
  const r = await t('range'); return { ok: r.includes('"startRow":0,"startCol":0,"endRow":2,"endCol":2'), detail: r };
});
await test('셀 블록', 'F5 + Shift+방향키: 블록 넓히기·줄이기, 표는 그대로', async () => {
  const T = await fresh(); const k0 = await t('key', T); await t('go', T, await t('idx', T, 1, 1)); await key('F5');
  await key('Shift+ArrowRight'); await key('Shift+ArrowDown'); const r1 = await t('range'); await key('Shift+ArrowLeft'); const r2 = await t('range');
  return { ok: r1.includes('"startRow":1,"startCol":1,"endRow":2,"endCol":2') && r2.includes('"endCol":1') && k0 === await t('key', T), detail: r1 + ' ' + r2 };
});
await test('셀 블록', 'F7 칸 전체 / F8 줄 전체', async () => {
  const T = await fresh(); await t('go', T, await t('idx', T, 1, 1)); await key('F5'); await key('F7'); const c = await t('range'); await key('Escape');
  await t('go', T, await t('idx', T, 1, 1)); await key('F5'); await key('F8'); const r = await t('range');
  return { ok: c.includes('"startRow":0,"startCol":1,"endRow":2,"endCol":1') && r.includes('"startRow":1,"startCol":0,"endRow":1,"endCol":2'), detail: c + ' ' + r };
});
await test('셀 블록', 'Esc 로 블록 풀고 그 셀 안 편집으로', async () => {
  const T = await fresh(); const i = await t('idx', T, 1, 2); await t('go', T, i); await key('F5'); await key('Escape');
  const m = await t('mode'); await typeText('x'); return { ok: m === 'cell' && (await t('text', T, i)) === 'x', detail: m };
});
await test('셀 블록', 'Delete: 고른 셀들 내용만 지움, ⌘Z 로 복구', async () => {
  const T = await fresh(); const k0 = await fill(T); await t('go', T, await t('idx', T, 0, 0)); await key('F5'); await key('F5'); await key('ArrowRight'); await key('ArrowDown'); await key('Delete'); await wait(200);
  const s = await t('snap', T); const cleared = s.cells.filter((c) => c.t === '').map((c) => `${c.r}${c.c}`).join();
  await key('Escape'); await undo(); const k2 = await t('key', T);
  return { ok: cleared === '00,01,10,11' && k2 === k0, detail: JSON.stringify({ cleared, restored: k2 === k0 }) };
});
// 맥 앱은 ⌘C/⌘V 키 다음에 메뉴가 copy/paste 이벤트를 보낸다 → 같은 순서로 흉내 낸다
const clipEvent = (type, text) => page.evaluate(({ type, text }) => { const dt = new DataTransfer(); if (text !== null) dt.setData('text/plain', text); const ta = window.__inputHandler.textarea; ta.focus(); ta.dispatchEvent(new ClipboardEvent(type, { clipboardData: dt, bubbles: true, cancelable: true })); return dt.getData('text/plain'); }, { type, text });
await test('셀 블록', '블록 복사 ⌘C → 다른 셀 ⌘V: 같은 모양으로 채움, 표 구조 그대로, ⌘Z 한 번', async () => {
  const T = await fresh(4, 4); await fill(T); await t('go', T, await t('idx', T, 0, 0)); await key('F5'); await key('F5'); await key('ArrowRight'); await key('ArrowDown');
  await key('Meta+c'); const tsv = await clipEvent('copy', null); const m1 = await t('mode'); await key('Escape');
  const k0 = await t('key', T);
  await t('go', T, await t('idx', T, 2, 2)); await key('F5'); await key('Meta+v'); await clipEvent('paste', tsv); await wait(300);
  const s = await t('snap', T); const g = (r, c) => s.cells.find((x) => x.r === r && x.c === c)?.t;
  const got = [g(2, 2), g(2, 3), g(3, 2), g(3, 3)].join(',');
  await key('Escape'); await undo(); const k2 = await t('key', T);
  return { ok: m1 === 'block' && tsv === 'A1\tB1\nA2\tB2' && got === 'A1,B1,A2,B2' && s.rows === 4 && s.cols === 4 && (await t('grid', T)) === 'ok' && k2 === k0, detail: JSON.stringify({ m1, tsv, got, undo: k2 === k0 }) };
});
await test('셀 블록', '블록 복사가 표 밖으로 넘치면 넘치는 셀만 건너뜀', async () => {
  const T = await fresh(3, 3); await fill(T); await t('go', T, await t('idx', T, 0, 0)); await key('F5'); await key('F5'); await key('ArrowRight'); await key('Meta+c'); const tsv = await clipEvent('copy', null); await key('Escape');
  await t('go', T, await t('idx', T, 2, 2)); await key('F5'); await key('Meta+v'); await clipEvent('paste', tsv); await wait(300);
  const s = await t('snap', T); return { ok: s.cells.find((x) => x.r === 2 && x.c === 2).t === 'A1' && s.rows === 3 && s.cols === 3, detail: s.cells.map((c) => c.t).join(',') };
});
await test('셀 블록', '블록 ⌘X: 복사하고 내용만 지움', async () => {
  const T = await fresh(); await fill(T); await t('go', T, await t('idx', T, 0, 0)); await key('F5'); await key('F5'); await key('ArrowRight'); await key('Meta+x'); await wait(200);
  const s = await t('snap', T); const empty = s.cells.filter((c) => c.t === '').map((c) => `${c.r}${c.c}`).join();
  return { ok: empty === '00,01' && s.cells.length === 9, detail: empty };
});
await test('셀 블록', '다른 곳에서 글을 복사했으면 셀 블록 붙이기 대신 그 글을 붙임', async () => {
  const T = await fresh(); await fill(T); await t('go', T, await t('idx', T, 0, 0)); await key('F5'); await key('Meta+c'); await clipEvent('copy', null); await key('Escape');
  await t('go', T, await t('idx', T, 1, 1)); await key('F5'); await key('Meta+v'); await clipEvent('paste', '바깥글'); await wait(300);
  const v = await t('text', T, await t('idx', T, 1, 1)); return { ok: v.includes('바깥글') && !v.includes('A1'), detail: JSON.stringify(v) };
});

// ── 4. 크기 조절 ──
await test('크기', '⌥⇧→ 셀 하나(한컴 Shift): 그 셀 넓어지고 오른쪽 이웃만 좁아짐, 표 폭 그대로', async () => {
  const T = await fresh(); const s0 = await t('snap', T); await t('go', T, await t('idx', T, 1, 0)); await key('F5'); await key('Alt+Shift+ArrowRight', 3); await key('Escape');
  const s1 = await t('snap', T); const W = (s, r) => s.cells.filter((c) => c.r === r).reduce((a, c) => a + c.w, 0);
  const moved = s1.cells.filter((c) => { const o = s0.cells.find((x) => x.i === c.i); return !o || o.w !== c.w; }).length;
  return { ok: W(s1, 1) === W(s0, 1) && moved >= 2 && (await t('grid', T)) === 'ok', detail: JSON.stringify({ moved, rows: s1.rows, cols: s1.cols }) };
});
await test('크기', '⌥← 칸 전체(한컴 Alt): 그 칸 모든 줄이 좁아지고 오른쪽 칸이 받음, 표 폭 그대로', async () => {
  const T = await fresh(); const s0 = await t('snap', T); await t('go', T, await t('idx', T, 1, 1)); await key('F5'); await key('Alt+ArrowLeft', 3); await key('Escape');
  const s1 = await t('snap', T); const W = (s, r) => s.cells.filter((c) => c.r === r).reduce((a, c) => a + c.w, 0);
  const col = (s, k) => s.cells.filter((c) => c.c === k).map((c) => c.w);
  const narrower = col(s1, 1).every((w, k) => w < col(s0, 1)[k]); const wider = col(s1, 2).every((w, k) => w > col(s0, 2)[k]);
  const same0 = col(s1, 0).join() === col(s0, 0).join();
  return { ok: narrower && wider && same0 && s1.cols === s0.cols && [0, 1, 2].every((r) => W(s1, r) === W(s0, r)) && (await t('grid', T)) === 'ok', detail: JSON.stringify({ c1: col(s1, 1), c2: col(s1, 2), cols: s1.cols }) };
});
await test('크기', '⌥↓ 줄 높이 늘림 / ⌥↑ 줄임, ⌘Z 원래대로', async () => {
  const T = await fresh(); const k0 = await t('key', T); const h0 = await t('rowH', T, 1); await t('go', T, await t('idx', T, 1, 1)); await key('F5');
  await key('Alt+ArrowDown', 3); const h1 = await t('rowH', T, 1); await key('Alt+ArrowUp'); const h2 = await t('rowH', T, 1); await key('Escape'); await undo(); const k1 = await t('key', T);
  return { ok: h1 > h0 && h2 < h1 && k1 === k0, detail: JSON.stringify({ h0, h1, h2, restored: k1 === k0 }) };
});
await test('크기', '⌘→ 칸 전체 넓히기', async () => {
  const T = await fresh(); const s0 = await t('snap', T); await t('go', T, await t('idx', T, 1, 1)); await key('F5'); await key('Meta+ArrowRight', 2); await key('Escape');
  const s1 = await t('snap', T); const col1 = (s) => s.cells.filter((c) => c.c === 1).map((c) => c.w);
  return { ok: col1(s1).every((w, k) => w > col1(s0)[k]) && (await t('grid', T)) === 'ok', detail: JSON.stringify({ before: col1(s0), after: col1(s1) }) };
});
await test('크기', 'W 너비 같게 / H 높이 같게', async () => {
  const T = await fresh(); await t('go', T, await t('idx', T, 0, 0)); await key('F5'); await key('Alt+ArrowRight', 4); await key('Escape');
  await t('go', T, await t('idx', T, 0, 0)); await key('F5', 3); await key('w'); await wait(200);
  const ws = (await t('snap', T)).cells.filter((c) => c.r === 0).map((c) => c.w);
  await key('Escape'); await t('go', T, await t('idx', T, 0, 0)); await key('F5'); await key('Alt+ArrowDown', 4); await key('Escape');
  await t('go', T, await t('idx', T, 0, 0)); await key('F5', 3); await key('h'); await wait(200);
  const hs = [0, 1, 2].map((r) => 0); const H = []; for (let r = 0; r < 3; r++) H.push(await t('rowH', T, r));
  return { ok: Math.max(...ws) - Math.min(...ws) <= 2 && Math.max(...H) - Math.min(...H) < 1, detail: JSON.stringify({ ws, H }) };
});

// ── 5. 줄·칸 추가/지우기 ──
for (const [id, dr, dc] of [['table:insert-row-above', 1, 0], ['table:insert-row-below', 1, 0], ['table:insert-col-left', 0, 1], ['table:insert-col-right', 0, 1], ['table:delete-row', -1, 0], ['table:delete-col', 0, -1]]) {
  await test('줄·칸', `${id} → 크기 맞고 격자 정상, ⌘Z/⌘⇧Z`, async () => {
    const T = await fresh(); const k0 = await fill(T); await t('go', T, await t('idx', T, 1, 1));
    await t('run', id); await wait(250); const s = await t('snap', T); const g = await t('grid', T); const k1 = await t('key', T);
    await undo(); const ku = await t('key', T); await redo(); const kr = await t('key', T);
    const ok = s.rows === 3 + dr && s.cols === 3 + dc && g === 'ok' && ku === k0 && kr === k1;
    return { ok, detail: JSON.stringify({ rows: s.rows, cols: s.cols, g, undo: ku === k0, redo: kr === k1 }) };
  });
}
await test('줄·칸', '⌥Enter 줄/칸 추가 창 → Enter', async () => {
  const T = await fresh(); await t('go', T, await t('idx', T, 1, 1)); await key('Alt+Enter'); await wait(300); const title = await t('dialog'); await key('Enter'); await wait(300);
  const s = await t('snap', T); return { ok: !!title && s.rows * s.cols > 9 && (await t('grid', T)) === 'ok', detail: JSON.stringify({ title, rows: s.rows, cols: s.cols }) };
});
await test('줄·칸', '⌥Delete 줄/칸 지우기 창 → Enter', async () => {
  const T = await fresh(); await t('go', T, await t('idx', T, 1, 1)); await key('Alt+Delete'); await wait(300); const title = await t('dialog'); await key('Enter'); await wait(300);
  const ok = await t('exists', T); const s = ok ? await t('snap', T) : { rows: 0, cols: 0 };
  return { ok: !!title && ok && s.rows * s.cols < 9 && (await t('grid', T)) === 'ok', detail: JSON.stringify({ title, rows: s.rows, cols: s.cols }) };
});
await test('줄·칸', '합친 셀 걸친 줄 추가/지우기 → 격자 정상', async () => {
  const T = await fresh(4, 4); await page.evaluate((T) => window.__wasm.doc.mergeTableCells(0, T.P, T.C, 1, 1, 2, 2), T); await page.evaluate(() => window.__inputHandler.afterEdit?.());
  await t('go', T, await t('idx', T, 1, 1)); await t('run', 'table:insert-row-below'); await wait(200); const g1 = await t('grid', T); const s1 = await t('snap', T);
  await t('go', T, await t('idx', T, 1, 1)); await t('run', 'table:delete-col'); await wait(200); const g2 = await t('exists', T) ? await t('grid', T) : 'gone';
  return { ok: g1 === 'ok' && g2 === 'ok', detail: JSON.stringify({ g1, rows1: s1.rows, g2 }) };
});

// ── 6. 합치기·나누기 ──
await test('합치기', 'F5 블록 2×2 → M 으로 합치기, 글 보존, ⌘Z', async () => {
  const T = await fresh(); const k0 = await fill(T); await t('go', T, await t('idx', T, 0, 0)); await key('F5'); await key('F5'); await key('ArrowRight'); await key('ArrowDown'); await key('m'); await wait(300);
  const s = await t('snap', T); const big = s.cells.find((c) => c.r === 0 && c.c === 0);
  const g = await t('grid', T); await key('Escape'); await undo(); const ku = await t('key', T);
  return { ok: big?.rs === 2 && big?.cs === 2 && /A1/.test(big.t) && /B2/.test(big.t) && g === 'ok' && ku === k0, detail: JSON.stringify({ span: [big?.rs, big?.cs], t: big?.t, g, undo: ku === k0 }) };
});
await test('나누기', 'F5 → S 셀 나누기 창 → Enter, 격자 정상, ⌘Z', async () => {
  const T = await fresh(); const k0 = await t('key', T); await t('go', T, await t('idx', T, 1, 1)); await key('F5'); await key('s'); await wait(300);
  const title = await t('dialog'); await key('Enter'); await wait(300); const s = await t('snap', T); const g = await t('grid', T);
  await key('Escape'); await undo(); const ku = await t('key', T);
  return { ok: !!title && s.cells.length > 9 && g === 'ok' && ku === k0, detail: JSON.stringify({ title, cells: s.cells.length, rows: s.rows, cols: s.cols, g, undo: ku === k0 }) };
});
await test('나누기', '합친 셀 다시 나누기(S) → 원래 칸 수', async () => {
  const T = await fresh(); await t('go', T, await t('idx', T, 0, 0)); await key('F5'); await key('F5'); await key('ArrowRight'); await key('m'); await wait(250); await key('Escape');
  await t('go', T, await t('idx', T, 0, 0)); await key('F5'); await key('s'); await wait(300); const title = await t('dialog'); await key('Enter'); await wait(300);
  const s = await t('snap', T); return { ok: !!title && s.cells.length === 9 && (await t('grid', T)) === 'ok', detail: JSON.stringify({ title, cells: s.cells.length }) };
});

// ── 7. 표 나누기·붙이기·캡션·지우기 ──
await test('표', '표 나누기(table:split) → 표 2개, 붙이기(table:attach) → 다시 1개', async () => {
  const n0 = await t('tables'); const T = await fresh(4, 3); await t('go', T, await t('idx', T, 2, 0)); await t('run', 'table:split'); await wait(300); const n1 = await t('tables');
  await t('go', T, await t('idx', T, 0, 0)); await t('run', 'table:attach'); await wait(300); const n2 = await t('tables');
  return { ok: n1 === n0 + 2 && n2 === n0 + 1, detail: JSON.stringify({ n0, n1, n2 }) };
});
await test('표', '캡션 넣기/빼기', async () => {
  const T = await fresh(); const k0 = await t('key', T); await t('go', T, await t('idx', T, 0, 0)); await t('run', 'table:caption-toggle'); await wait(250);
  const has = await page.evaluate((T) => { try { return JSON.stringify(window.__wasm.getTableProperties?.(0, T.P, T.C) ?? {}).includes('aption'); } catch (e) { return 'err ' + e.message; } }, T);
  await key('Escape'); await undo(); return { ok: (await t('key', T)) === k0, detail: JSON.stringify({ has }) };
});
await test('표', '표 고르고 Delete → 표 지움, ⌘Z 로 복구', async () => {
  const n0 = await t('tables'); const T = await fresh(); await t('go', T, await t('idx', T, 0, 0));
  await page.evaluate(() => { const ih = window.__inputHandler; ih.cursor.enterTableObjectSelection(); ih.eventBus?.emit?.('table-object-selection-changed', true); }); await wait(100);
  await key('Delete'); await wait(300); const n1 = await t('tables'); await undo(); const n2 = await t('tables');
  return { ok: n1 === n0 && n2 === n0 + 1, detail: JSON.stringify({ n0, n1, n2 }) };
});
await test('표', '셀 속성 창(P)·테두리(L, 여러 셀 B)·배경(C, 여러 셀 F) 열고 닫기', async () => {
  const T = await fresh(); const titles = [];
  for (const k of ['p', 'l', 'c', 'b', 'f']) { await t('go', T, await t('idx', T, 1, 1)); await key('F5'); if (k === 'b' || k === 'f') { await key('F5'); await key('ArrowRight'); } await key(k); await wait(300); titles.push(await t('dialog')); await key('Escape'); await wait(150); await key('Escape'); }
  const open = await page.evaluate(() => !!document.querySelector('.modal-overlay'));
  return { ok: titles.every(Boolean) && !open, detail: JSON.stringify(titles) };
});
await test('표', '셀 속성 창 Enter 로 확인해도 표 그대로', async () => {
  const T = await fresh(); const k0 = await t('key', T); await t('go', T, await t('idx', T, 1, 1)); await key('F5'); await key('p'); await wait(300); await key('Enter'); await wait(300);
  const open = await page.evaluate(() => !!document.querySelector('.modal-overlay')); const k1 = await t('key', T);
  if (open) await key('Escape');
  return { ok: !open && k1 === k0, detail: JSON.stringify({ open, same: k1 === k0 }) };
});

// ── 8. 계산 ──
await test('계산', '숫자 넣고 Ctrl+Shift+H 왼쪽 합계 / Ctrl+Shift+V 위쪽 합계', async () => {
  const T = await fresh(2, 3); for (const [c, v] of [[0, '10'], [1, '32']]) { await t('go', T, await t('idx', T, 0, c)); await typeText(v); }
  await t('go', T, await t('idx', T, 0, 2)); await key('Control+Shift+h'); await wait(300); const v = await t('text', T, await t('idx', T, 0, 2));
  await t('go', T, await t('idx', T, 1, 0)); await key('Control+Shift+v'); await wait(300); const v2 = await t('text', T, await t('idx', T, 1, 0));
  return { ok: /42/.test(v) && /10/.test(v2), detail: JSON.stringify({ v, v2 }) };
});

// ── 9. 연속 작업 되돌리기 ──
await test('되돌리기', '여러 작업 뒤 ⌘Z 끝까지 → 처음, ⌘⇧Z 끝까지 → 마지막', async () => {
  const T = await fresh(4, 4); const k0 = await t('key', T); let steps = 0;
  await t('go', T, await t('idx', T, 0, 0)); await typeText('첫'); steps++; await key('Escape');
  await t('go', T, await t('idx', T, 1, 1)); await key('F5'); await key('Alt+ArrowRight', 2); steps++; await key('Escape');
  await t('go', T, await t('idx', T, 2, 2)); await t('run', 'table:insert-row-below'); await wait(200); steps++;
  await t('go', T, await t('idx', T, 0, 1)); await key('F5'); await key('F5'); await key('ArrowRight'); await key('m'); await wait(200); steps++; await key('Escape');
  await t('go', T, await t('idx', T, 3, 3)); await t('run', 'table:delete-col'); await wait(200); steps++;
  const kEnd = await t('key', T);
  let n = 0; while (n < 30 && (await t('key', T)) !== k0) { await undo(); n++; } const kU = await t('key', T);
  for (let i = 0; i < n; i++) await redo(); const kR = await t('key', T);
  return { ok: kU === k0 && kR === kEnd && (await t('grid', T)) === 'ok', detail: JSON.stringify({ steps, undos: n, undoToStart: kU === k0, redoToEnd: kR === kEnd }) };
});

// ── 10. 저장·다시 열기 ──
for (const fmt of ['hwp', 'hwpx']) {
  await test('저장', `${fmt} 저장 → 다시 열기: 칸·합침·나눔·폭·높이·글 그대로`, async () => {
    const T = await fresh(4, 4); await fill(T);
    await page.evaluate((T) => { const d = window.__wasm.doc; d.mergeTableCells(0, T.P, T.C, 0, 0, 1, 1); d.splitTableCellInto(0, T.P, T.C, 2, 2, 2, 2, true, false); window.__inputHandler.afterEdit?.(); }, T);
    await t('go', T, await t('idx', T, 3, 0)); await key('F5'); await key('Alt+ArrowRight', 2); await key('Alt+ArrowDown', 2); await key('Escape');
    await t('go', T, await t('idx', T, 3, 3), 2); await key('Enter'); await typeText('둘째 줄'); await key('Escape');
    const before = await t('key', T); const gb = await t('grid', T);
    const job = page.evaluate((fmt) => window.__t.reopen(fmt).then(() => 'ok', (e) => 'ERR ' + e.message), fmt);
    // 헤드리스 Chrome 에만 뜨는 '로컬 글꼴 감지' 안내 창은 닫는다(맥 앱 WKWebView 에는 없음)
    let done = null; job.then((r) => { done = r; });
    for (let k = 0; k < 80 && done === null; k++) { if (await t('dialog')) await page.keyboard.press('Escape'); await wait(100); }
    if (done !== 'ok') return { ok: false, detail: 'reopen ' + done };
    await wait(800);
    const after = await t('key', T); const ga = await t('grid', T);
    const diff = before === after ? '' : `\n  before=${before.slice(0, 400)}\n  after =${after.slice(0, 400)}`;
    return { ok: before === after && gb === 'ok' && ga === 'ok', detail: `grid=${gb}/${ga}${diff}` };
  });
}

await finish();
