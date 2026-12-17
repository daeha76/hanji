// 표 기능 점검 3 — 한컴 표 메뉴에서 빠졌던 기능: 자동 채우기·표 뒤집기·정렬·셀 붙이기 창·
// 문자열↔표·표마당·표 그리기/지우개. 실제 키·창을 눌러 보고 엔진 격자·셀 글·되돌리기·다시 열기로 판정한다.
// 헤드리스라 화면에는 아무것도 뜨지 않는다.
//
// 실행: 개발 서버 준비는 hancom-keys-check.mjs 첫머리와 같다. 그다음
//   node web/tools/table-tools-check.mjs
import { page, t, wait, key, typeText, test, fresh, undo, redo, fill, finish } from './table-check-harness.mjs';

await page.evaluate(() => {
  const w = window.__wasm;
  const ov = () => document.querySelector('.modal-overlay');
  Object.assign(window.__t, {
    put(T, i, s) { w.insertTextInCell(0, T.P, T.C, i, 0, 0, s); window.__inputHandler.afterEdit?.(); },
    rows(T) { const s = this.snap(T); const m = Array.from({ length: s.rows }, () => Array(s.cols).fill(null)); for (const c of s.cells) m[c.r][c.c] = c.t; return JSON.stringify(m); },
    cp(T, i) { return w.getCellProperties(0, T.P, T.C, i); },
    radio(id, v) { const el = ov().querySelector(`input[name="tt-${id}"][value="${v}"]`); el.click(); return !!el; },
    field(id, v) { const el = ov().querySelector(`[data-field="${id}"] input, [data-field="${id}"] select`); if (el.type === 'checkbox') el.checked = v; else el.value = v; return true; },
    ok() { ov().querySelector('.dialog-btn-primary').click(); return true; },
    madang(i) { ov().querySelector(`.table-madang-item[data-index="${i}"]`).click(); return true; },
    bodyText() { const out = []; for (let p = 0; p < w.getParagraphCount(0); p++) { const L = w.getParagraphLength(0, p); out.push(L ? w.getTextRange(0, p, 0, L) : ''); } return JSON.stringify(out); },
    selectParas(a, b) { const ih = window.__inputHandler; ih.cursor.moveTo({ sectionIndex: 0, paragraphIndex: a, charOffset: 0 }); ih.cursor.setAnchor?.(); ih.cursor.moveTo({ sectionIndex: 0, paragraphIndex: b, charOffset: w.getParagraphLength(0, b) }); ih.updateCaret?.(); return ih.cursor.hasSelection(); },
  });
});
const block = async (T, r0, c0, r1, c1) => {
  await t('go', T, await t('idx', T, r0, c0)); await key('F5');
  if (r1 > r0 || c1 > c0) { await key('F5'); await key('ArrowRight', c1 - c0); await key('ArrowDown', r1 - r0); }
  return t('range');
};
const J = (s) => JSON.parse(s);
/** 저장 → 다시 열기 (헤드리스 Chrome 에만 뜨는 '로컬 글꼴 감지' 창은 닫는다) */
const reopen = async (fmt) => {
  const job = page.evaluate((fmt) => window.__t.reopen(fmt).then(() => 'ok', (e) => 'ERR ' + e.message), fmt);
  let done = null; job.then((r) => { done = r; });
  for (let k = 0; k < 80 && done === null; k++) { if (await t('dialog')) await page.keyboard.press('Escape'); await wait(100); }
  await wait(800);
  return done;
};

// ── 자동 채우기 ──
await test('자동 채우기', '5×5 에 1,2 → 1~25 (A 키), 되돌리기', async () => {
  const T = await fresh(5, 5);
  await t('put', T, 0, '1'); await t('put', T, 1, '2');
  const before = await t('rows', T);
  await block(T, 0, 0, 4, 4); await key('a'); await wait(300);
  const got = J(await t('rows', T)).flat();
  const okFill = got.join(',') === Array.from({ length: 25 }, (_, i) => i + 1).join(',');
  await undo();
  return { ok: okFill && (await t('rows', T)) === before, detail: got.slice(0, 6).join(',') };
});
await test('자동 채우기', '요일 목록·칸 방향(4줄×2칸은 위→아래)', async () => {
  const T = await fresh(4, 2);
  await t('put', T, 0, '월요일'); await t('put', T, 1, '제1호');
  await block(T, 0, 0, 3, 1); await t('run', 'table:autofill'); await wait(300);
  const m = J(await t('rows', T));
  return { ok: m.map((r) => r[0]).join() === '월요일,화요일,수요일,목요일' && m.map((r) => r[1]).join() === '제1호,제1호,제1호,제1호', detail: JSON.stringify(m) };
});

// ── 표 뒤집기 ──
const flipVia = async (T, mode, rotate = 'none') => {
  await t('go', T, 0); await key('F5'); await key('t'); await wait(200);
  if (!(await t('dialog'))?.includes('표 뒤집기')) return false;
  await t('radio', 'mode', mode); await t('radio', 'rotate', rotate); await t('ok'); await wait(400);
  return true;
};
const merged = async () => {
  const T = await fresh(3, 3);
  await page.evaluate((T) => { const w = window.__wasm; w.mergeTableCells(0, T.P, T.C, 0, 0, 0, 1); w.mergeTableCells(0, T.P, T.C, 1, 2, 2, 2); window.__inputHandler.afterEdit?.(); }, T);
  await fill(T); return T;
};
for (const [mode, rotate, expect] of [
  ['cols', 'none', '[["C1","A1",null],["C2","B2","A2"],[null,"B3","A3"]]'],
  ['rows', 'none', '[["A3","B3","C2"],["A2","B2",null],["A1",null,"C1"]]'],
  ['rows', 'r180', '[["C2","B3","A3"],[null,"B2","A2"],["C1","A1",null]]'],
]) {
  await test('표 뒤집기', `${mode}/${rotate} — 합친 셀 포함, 격자·되돌리기·다시 열기`, async () => {
    const T = await merged(); const before = await t('key', T);
    if (!(await flipVia(T, mode, rotate))) return { ok: false, detail: 'no dialog' };
    const m = await t('rows', T); const grid = await t('grid', T);
    const re = await reopen('hwpx');
    const again = await t('rows', T);
    return { ok: m === expect && grid === 'ok' && again === m && re === 'ok', detail: `${m} grid=${grid} reopen=${re}` };
  });
}
await test('표 뒤집기', '줄/칸(대각선)·시계 90°', async () => {
  const T = await fresh(2, 3); await fill(T);
  await flipVia(T, 'transpose'); const a = await t('rows', T);
  const T2 = await fresh(2, 3); await fill(T2);
  await flipVia(T2, 'rows', 'cw90'); const b = await t('rows', T2);
  return { ok: a === '[["A1","A2"],["B1","B2"],["C1","C2"]]' && b === '[["A2","A1"],["B2","B1"],["C2","C1"]]', detail: `${a} ${b}` };
});
await test('표 뒤집기', '배경·테두리가 셀을 따라가고 좌우 테두리가 바뀐다', async () => {
  const T = await fresh(2, 2);
  await page.evaluate((T) => { window.__wasm.setCellProperties(0, T.P, T.C, 0, { fillType: 'solid', fillColor: '#ff0000', borderLeft: { type: 1, width: 5, color: '#0000ff' } }); }, T);
  await flipVia(T, 'cols');
  const p = await t('cp', T, await t('idx', T, 0, 1));
  return { ok: p.fillColor === '#ff0000' && p.borderRight.width === 5, detail: JSON.stringify([p.fillColor, p.borderLeft.width, p.borderRight.width]) };
});

// ── 정렬 ──
await test('정렬', '숫자 내림차순 + 이름 오름차순, 블록 밖 줄은 그대로, 되돌리기', async () => {
  const T = await fresh(5, 2);
  const data = [['이름', '점수'], ['홍길동', '90'], ['임꺽정', '80'], ['황진이', '90'], ['강감찬', '100']];
  for (let r = 0; r < 5; r++) for (let c = 0; c < 2; c++) await t('put', T, await t('idx', T, r, c), data[r][c]);
  const before = await t('rows', T);
  await block(T, 1, 0, 4, 1); await t('run', 'table:sort'); await wait(200);
  await t('field', 'col1', '1'); await t('field', 'fmt1', 'number'); await t('field', 'desc1', true);
  await t('field', 'col2', '0'); await t('ok'); await wait(400);
  const m = J(await t('rows', T)).map((r) => r[0]).join();
  await undo();
  return { ok: m === '이름,강감찬,홍길동,황진이,임꺽정' && (await t('rows', T)) === before, detail: m };
});

// ── 셀 붙이기 ──
for (const [mode, expect] of [
  ['contents', '[["A1","B1","C1"],["A2","A1","B1"],["A3","A2","B2"]]'],
  ['insert-above', '[["A1","B1","C1"],["","A1","B1"],["","A2","B2"],["A2","B2","C2"],["A3","B3","C3"]]'],
  ['insert-right', '[["A1","B1","","","C1"],["A2","B2","A1","B1","C2"],["A3","B3","A2","B2","C3"]]'],
  ['overwrite', '[["A1","B1","C1"],["A2","A1","B1"],["A3","A2","B2"]]'],
]) {
  await test('셀 붙이기', `⌘V → 창 → ${mode}`, async () => {
    const T = await fresh(3, 3); await fill(T);
    await block(T, 0, 0, 1, 1); await key('Meta+c'); await key('Escape'); await key('Escape');
    await t('go', T, await t('idx', T, 1, 1));
    await page.evaluate(() => { const dt = new DataTransfer(); dt.setData('text/plain', 'A1\tB1\nA2\tB2'); window.__inputHandler.textarea.dispatchEvent(new ClipboardEvent('paste', { clipboardData: dt, bubbles: true, cancelable: true })); });
    await wait(200);
    if (!(await t('dialog'))?.includes('셀 붙이기')) return { ok: false, detail: 'no dialog' };
    await t('radio', 'mode', mode); await t('ok'); await wait(400);
    const m = await t('rows', T); const grid = await t('grid', T);
    return { ok: m === expect && grid === 'ok', detail: `${m} ${grid}` };
  });
}

await test('셀 붙이기', '⌘V → 창 → 셀 안에 표로 넣기(2×2 중첩 표), 되돌리기', async () => {
  const T = await fresh(3, 3); await fill(T);
  await block(T, 0, 0, 1, 1); await key('Meta+c'); await key('Escape'); await key('Escape');
  const at = await t('idx', T, 1, 1);
  await t('go', T, at);
  await page.evaluate(() => { const dt = new DataTransfer(); dt.setData('text/plain', 'A1\tB1\nA2\tB2'); window.__inputHandler.textarea.dispatchEvent(new ClipboardEvent('paste', { clipboardData: dt, bubbles: true, cancelable: true })); });
  await wait(200);
  if (!(await t('dialog'))?.includes('셀 붙이기')) return { ok: false, detail: 'no dialog' };
  await t('radio', 'mode', 'nested'); await t('ok'); await wait(400);
  const nested = () => page.evaluate(([T, at]) => {
    const w = window.__wasm; const n = w.getCellParagraphCount(0, T.P, T.C, at);
    for (let p = 0; p < n; p++) for (let k = 0; k < 4; k++) {
      try {
        const base = { controlIndex: T.C, cellIndex: at, cellParaIndex: p };
        const d = w.getTableDimensionsByPath(0, T.P, JSON.stringify([base, { controlIndex: k, cellIndex: 0, cellParaIndex: 0 }]));
        const txt = [0, 1, 2, 3].map((i) => { const path = JSON.stringify([base, { controlIndex: k, cellIndex: i, cellParaIndex: 0 }]); const L = w.doc.getCellParagraphLengthByPath?.(0, T.P, path); return L ? w.doc.getTextInCellByPath(0, T.P, path, 0, L) : '?'; });
        return `${d.rowCount}x${d.colCount}:${txt.join(',')}`;
      } catch { /* 표 아님 */ }
    }
    return null;
  }, [T, at]);
  const got = await nested();
  await undo(); const after = await nested();
  return { ok: !!got && got.startsWith('2x2') && after === null && (await t('grid', T)) === 'ok', detail: `${got} / undo ${after}` };
});

// ── 문자열 ↔ 표 ──
await test('문자열↔표', '쉼표 문단 3개 → 3×3 표 → 탭 문자열', async () => {
  const before = await t('tables');
  const n = await page.evaluate(() => { const w = window.__wasm; let p = w.getParagraphCount(0) - 1; const lines = ['a,b,c', 'd,e', 'f,g,h']; const start = p + 1; for (const l of lines) { w.splitParagraph(0, p, w.getParagraphLength(0, p)); p++; w.insertText(0, p, 0, l); } window.__inputHandler.afterEdit?.(); return start; });
  await t('selectParas', n, n + 2);
  await t('run', 'table:text-to-table'); await wait(200);
  await t('radio', 'mode', 'comma'); await t('ok'); await wait(400);
  const made = (await t('tables')) === before + 1;
  const T = await page.evaluate(() => { const p = window.__inputHandler.cursor.getPosition(); return { P: p.parentParaIndex, C: p.controlIndex }; });
  const m = await t('rows', T);
  await t('run', 'table:table-to-text'); await wait(200);
  await t('radio', 'mode', 'tab'); await t('ok'); await wait(400);
  const text = J(await t('bodyText'));
  const at = text.indexOf('a\tb\tc');
  const back = text.slice(at, at + 3).join('|');
  return { ok: made && m === '[["a","b","c"],["d","e",""],["f","g","h"]]' && back === 'a\tb\tc|d\te\t|f\tg\th' && (await t('tables')) === before, detail: `${m} ${back}` };
});

// ── 표마당 ──
await test('표마당', '색 채우기 서식: 제목 줄 배경·굵게·무늬, 되돌리기', async () => {
  const T = await fresh(4, 3); await fill(T);
  await t('go', T, 0); await t('run', 'table:madang'); await wait(200);
  if ((await t('dialog')) !== '표마당×' && !(await t('dialog'))?.startsWith('표마당')) return { ok: false, detail: 'no dialog' };
  await t('madang', 2); await t('ok'); await wait(400);
  const h = await t('cp', T, await t('idx', T, 0, 0)); const b1 = await t('cp', T, await t('idx', T, 1, 0)); const b2 = await t('cp', T, await t('idx', T, 2, 0));
  const bold = await page.evaluate((T) => window.__wasm.getCellCharPropertiesAt?.(0, T.P, T.C, 0, 0, 0)?.bold ?? null, T);
  await undo();
  const u = await t('cp', T, await t('idx', T, 0, 0));
  return { ok: h.fillColor === '#2f5597' && b1.fillColor === '#dae3f3' && b2.fillType === 'none' && bold !== false && u.fillType === 'none', detail: JSON.stringify([h.fillColor, b1.fillColor, b2.fillType, bold, u.fillType]) };
});

// ── 표 그리기/지우개 ──
await page.evaluate(() => {
  const w = window.__wasm;
  Object.assign(window.__t, {
    /** 셀 상자 안 비율 위치(fx,fy)의 화면 좌표. 끌기는 그리기 판에 직접 보낸다 */
    pt(T, idx, fx, fy) {
      const ih = window.__inputHandler; const sc = document.querySelector('#scroll-content');
      const b = w.getTableCellBboxes(0, T.P, T.C).find((c) => c.cellIdx === idx);
      const zoom = ih.viewportManager.getZoom(); const vs = ih.virtualScroll; const r = sc.getBoundingClientRect();
      return { x: r.left + vs.getPageLeftResolved(b.pageIndex, sc.clientWidth) + (b.x + b.w * fx) * zoom, y: r.top + vs.getPageOffset(b.pageIndex) + (b.y + b.h * fy) * zoom };
    },
    drag(a, b) {
      const pane = document.querySelector('.table-draw-pane'); if (!pane) return false;
      const ev = (type, p, el) => el.dispatchEvent(new MouseEvent(type, { bubbles: true, cancelable: true, button: 0, clientX: p.x, clientY: p.y }));
      ev('mousedown', a, pane); ev('mousemove', { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 }, pane); ev('mousemove', b, pane); ev('mouseup', b, pane);
      return true;
    },
    paneMode() { return document.querySelector('.table-draw-pane')?.dataset.mode ?? null; },
    dims(T) { const d = w.getTableDimensions(0, T.P, T.C); return `${d.rowCount}x${d.colCount}/${d.cellCount}`; },
  });
});
const drawStroke = async (mode, T, a, b) => {
  if ((await t('paneMode')) !== mode) { await t('run', mode === 'draw' ? 'table:draw' : 'table:eraser'); await wait(100); }
  const ok = await t('drag', await t('pt', T, ...a), await t('pt', T, ...b)); await wait(300); return ok;
};
await test('표 그리기', '가로로 그으면 지나간 줄의 셀이 위아래로 나뉜다, 되돌리기', async () => {
  const T = await fresh(2, 2);
  const before = await t('dims', T);
  await drawStroke('draw', T, [0, 0.05, 0.5], [1, 0.95, 0.5]);
  const after = await t('dims', T);
  await undo(); const back = await t('dims', T);
  return { ok: before === '2x2/4' && after === '3x2/6' && back === before, detail: `${before} → ${after} → ${back}` };
});
await test('표 그리기', '한 셀만 세로로 그으면 그 셀만 좌우로 나뉜다', async () => {
  const T = await fresh(2, 2);
  await drawStroke('draw', T, [0, 0.3, 0.05], [0, 0.3, 0.95]);
  const d = await t('dims', T);
  return { ok: d === '2x3/5', detail: d };
});
await test('표 그리기', 'Esc 로 끝나고 표 밖 클릭으로도 끝난다', async () => {
  const T = await fresh(2, 2);
  await t('run', 'table:draw'); await wait(80);
  const on = await t('paneMode'); await key('Escape'); const off1 = await t('paneMode');
  await t('run', 'table:eraser'); await wait(80);
  const p = await t('pt', T, 3, 1, 1); await t('drag', { x: p.x + 300, y: p.y + 200 }, { x: p.x + 300, y: p.y + 200 }); await wait(100);
  const off2 = await t('paneMode');
  return { ok: on === 'draw' && off1 === null && off2 === null, detail: `${on}/${off1}/${off2}` };
});
await test('표 그리기', '그은 높이만큼 위 셀 높이가 정해진다 (1/4 지점)', async () => {
  const T = await fresh(1, 1);
  const h0 = (await t('cp', T, 0)).height;
  await drawStroke('draw', T, [0, 0.02, 0.25], [0, 0.98, 0.25]);
  const h1 = (await t('cp', T, 0)).height; const d = await t('dims', T);
  await key('Escape');
  return { ok: d === '2x1/2' && Math.abs(h1 / h0 - 0.25) < 0.08, detail: `${d} ${h1}/${h0}` };
});
await test('표 그리기', '빈 곳에 사각형을 그리면 새 표', async () => {
  const T = await fresh(1, 1);
  const before = await t('tables');
  const p = await t('pt', T, 0, 0, 1);
  await t('run', 'table:draw'); await wait(80);
  await t('drag', { x: p.x, y: p.y + 60 }, { x: p.x + 200, y: p.y + 120 }); await wait(400);
  const after = await t('tables'); await key('Escape');
  return { ok: after !== before, detail: `${before} → ${after}` };
});
await test('표 지우개', '같은 폭으로 맞닿은 두 셀 사이 선을 지우면 합쳐진다, 되돌리기', async () => {
  const T = await fresh(2, 2); await fill(T);
  await drawStroke('erase', T, [0, 0.05, 1], [0, 0.95, 1]);
  const d = await t('dims', T);
  await undo(); const back = await t('dims', T);
  await key('Escape');
  return { ok: d === '2x2/3' && back === '2x2/4', detail: `${d} → ${back}` };
});
await test('표 지우개', '맞닿은 짝이 다르면 선만 투명하게', async () => {
  const T = await fresh(2, 2);
  await page.evaluate((T) => { window.__wasm.mergeTableCells(0, T.P, T.C, 1, 0, 1, 1); window.__inputHandler.afterEdit?.(); }, T); await wait(300);
  const merged = await t('dims', T);
  await drawStroke('erase', T, [0, 0.05, 1], [0, 0.95, 1]);
  const bt = (await t('cp', T, 0)).borderBottom?.type;
  await key('Escape');
  return { ok: merged === '2x2/3' && (await t('dims', T)) === '2x2/3' && bt === 0, detail: `${merged} bottom=${bt}` };
});

// ── 쉬운 계산식·메뉴 ──
await test('쉬운 계산식', '메뉴 가로 합계·세로 평균, 되돌리기', async () => {
  const T = await fresh(3, 4);
  for (const [i, v] of [[0, '10'], [1, '20'], [2, '30'], [4, '2'], [8, '4']]) await t('put', T, i, v);
  await t('go', T, 3); await t('run', 'table:easy-sum-row'); await wait(300);
  const sum = await t('text', T, 3);
  await t('go', T, await t('idx', T, 2, 1)); await t('run', 'table:easy-avg-col'); await wait(300);
  const avg = await t('text', T, await t('idx', T, 2, 1));
  await undo(); await undo();
  return { ok: sum === '60' && avg === '20' && (await t('text', T, 3)) === '', detail: `${sum} ${avg}` };
});
await test('표 메뉴', '표 나누기·붙이기·쉬운 계산식이 표 메뉴에 있음', async () => {
  const ids = await page.evaluate(() => ['table:split', 'table:attach', 'table:formula', 'table:easy-sum-row', 'table:easy-product-col'].filter((id) => document.querySelector(`.md-item[data-cmd="${id}"]`)));
  return { ok: ids.length === 5, detail: ids.join(',') };
});

await finish();
