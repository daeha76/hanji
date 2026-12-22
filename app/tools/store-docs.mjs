// 스토어 스크린샷용 예시 문서를 만든다(실제 개인 문서를 쓰지 않으려고).
//   node app/tools/store-docs.mjs <web/.vendor/rhwp-*/pkg 절대경로> <결과.hwp> report|letter
// rhwp WASM 엔진으로 빈 문서에 글·서식·표를 넣어 HWP로 저장한다.
import fs from 'node:fs';
const [pkg, out, kind] = process.argv.slice(2);
const mod = await import(pkg + '/rhwp.js');
mod.initSync({ module: fs.readFileSync(pkg + '/rhwp_bg.wasm') });
const doc = mod.HwpDocument.createEmpty(); doc.createBlankDocument();
const ok = (r, what) => { const j = JSON.parse(r); if (j.ok === false) throw new Error(what + ': ' + r); return j; };
const paras = [];
// 1) 글자를 다 넣고 문단을 나눈다
function L(text, char, para, spans = []) { paras.push({ text, char, para, spans }); }
const pt = (n) => n * 100;

if (kind === 'report') {
  L('2026년 4분기 업무 보고', { bold: true, fontSize: pt(20) }, { alignment: 'center' });
  L('기획팀 · 2026. 12. 17.', { fontSize: pt(10), textColor: '#666666' }, { alignment: 'right' });
  L('');
  L('1. 주요 성과', { bold: true, fontSize: pt(13), textColor: '#1F4E8C' });
  L('  ○ 신규 고객사 12곳과 계약을 맺어 연간 목표의 108%를 달성했습니다.', null, null, [['12곳', { bold: true }], ['108%', { bold: true, textColor: '#1F4E8C' }]]);
  L('  ○ 문서 처리 시간을 평균 3일에서 1일로 줄였습니다.', null, null, [['1일로 줄였습니다', { bold: true, textColor: '#C00000' }]]);
  L('  ○ 사내 교육 4회를 진행했고 만족도는 4.7점(5점 만점)이었습니다.');
  L('');
  L('2. 분기 실적', { bold: true, fontSize: pt(13), textColor: '#1F4E8C' });
  L('TABLE');
  L('');
  L('3. 다음 분기 계획', { bold: true, fontSize: pt(13), textColor: '#1F4E8C' });
  L('  ○ 1월: 고객 만족도 조사와 개선 과제 선정', null, null, [['1월:', { bold: true }]]);
  L('  ○ 2월: 전자 결재 양식을 한글 문서로 통일', null, null, [['2월:', { bold: true }]]);
  L('  ○ 3월: 상반기 예산 확정 및 인력 충원', null, null, [['3월:', { bold: true }]]);
} else if (kind === 'letter') {
  L('가정통신문', { bold: true, fontSize: pt(24) }, { alignment: 'center' });
  L('겨울방학 생활 안내', { fontSize: pt(14), textColor: '#2E7D32' }, { alignment: 'center' });
  L('');
  L('학부모님, 안녕하십니까?', { bold: true });
  L('한 해 동안 보내 주신 관심과 사랑에 깊이 감사드립니다. 2026학년도 겨울방학을 맞아 학생들이 건강하고 보람찬 방학을 보낼 수 있도록 다음과 같이 안내해 드립니다.');
  L('');
  L('1. 방학 기간: 2026. 12. 31.(목) ~ 2027. 2. 28.(일)', null, null, [['2026. 12. 31.(목) ~ 2027. 2. 28.(일)', { bold: true }]]);
  L('2. 개학일: 2027. 3. 2.(화) 오전 8시 40분까지 등교', null, null, [['2027. 3. 2.(화) 오전 8시 40분', { bold: true, textColor: '#C00000' }]]);
  L('3. 방학 중 돌봄교실: 평일 오전 9시 ~ 오후 5시 운영');
  L('4. 생활 안전: 빙판길 조심, 외출 시 보호자에게 행선지 알리기', null, null, [['빙판길 조심', { underline: true }]]);
  L('');
  L('2026년 12월 17일', null, { alignment: 'center' });
  L('한지초등학교장', { bold: true, fontSize: pt(16) }, { alignment: 'center' });
}
for (let i = 0; i < paras.length; i++) {
  const t = paras[i].text === 'TABLE' ? '' : paras[i].text;
  if (t) ok(doc.insertText(0, i, 0, t), 'insert');
  if (i < paras.length - 1) ok(doc.splitParagraph(0, i, t.length), 'split');
}
for (let i = 0; i < paras.length; i++) {
  const { text, char, para, spans } = paras[i];
  if (text === 'TABLE') continue;
  if (char && text) ok(doc.applyCharFormat(0, i, 0, text.length, JSON.stringify(char)), 'char ' + i);
  for (const [w, f] of spans) { const s = text.indexOf(w); if (s < 0) throw new Error('span ' + w); ok(doc.applyCharFormat(0, i, s, s + w.length, JSON.stringify(f)), 'span ' + i); }
  if (para) ok(doc.applyParaFormat(0, i, JSON.stringify(para)), 'para ' + i);
}
const ti = paras.findIndex(x => x.text === 'TABLE');
if (ti >= 0) {
  const rows = [['구분', '10월', '11월', '12월'], ['매출(백만 원)', '420', '465', '512'], ['신규 계약(건)', '3', '4', '5'], ['고객 문의(건)', '128', '97', '84']];
  const r = ok(doc.createTable(0, ti, 0, rows.length, 4), 'table');
  for (let rI = 0; rI < rows.length; rI++) for (let c = 0; c < 4; c++) {
    const cell = rI * 4 + c;
    ok(doc.insertTextInCell(0, r.paraIdx, r.controlIdx, cell, 0, 0, rows[rI][c]), 'cell');
    ok(doc.applyParaFormatInCell(0, r.paraIdx, r.controlIdx, cell, 0, JSON.stringify({ alignment: 'center' })), 'cellpara');
    if (rI === 0) ok(doc.applyCharFormatInCell(0, r.paraIdx, r.controlIdx, cell, 0, 0, rows[rI][c].length, JSON.stringify({ bold: true })), 'cellbold');
  }
}
if (process.argv[5] === "memo") {
  ok(doc.insertMemo(0, 4, 16, 25, JSON.stringify({ author: '김팀장', text: '계약 고객사 목록을 붙임으로 첨부해 주세요.' })), 'memo');
  ok(doc.insertMemo(0, 5, 24, 28, JSON.stringify({ author: '박대리', text: '측정 기준(접수~완료)을 한 줄 덧붙이면 좋겠어요.' })), 'memo2');
}
fs.writeFileSync(out, doc.exportHwp());
console.log('ok', out, doc.pageCount);
