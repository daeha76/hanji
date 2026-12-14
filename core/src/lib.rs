//! hwpcore — rhwp 엔진을 맥 에디터에서 쓰기 위한 얇은 코어.
//!
//! 비유: rhwp가 "서류 정리 담당자"라면, 이 크레이트는 담당자 앞의 접수 창구다.
//! 서류를 받고(open), 보여 주고(render), 고친 뒤(insert_text),
//! **다시 넣기 전에 한 번 더 확인(save_verified)**하는 절차만 책임진다.

mod format;
pub mod ffi;

pub use format::Format;
use rhwp::DocumentCore;
use std::fmt;

/// 열기 실패
#[derive(Debug)]
pub struct OpenError(pub String);

impl fmt::Display for OpenError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "문서를 열 수 없어요: {}", self.0)
    }
}

/// 저장 실패 — 어떤 경우든 원본 파일은 건드리지 않는다는 전제
#[derive(Debug)]
pub enum SaveError {
    /// 엔진이 바이트를 만들지 못함
    Serialize(String),
    /// 만든 바이트를 다시 열 수 없음 (손상)
    Reopen(String),
    /// 다시 열었지만 쪽수/텍스트가 저장 직전 문서와 다름
    Mismatch(String),
}

impl fmt::Display for SaveError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            SaveError::Serialize(m) => write!(f, "저장 파일 생성 실패: {m}"),
            SaveError::Reopen(m) => write!(f, "저장본을 다시 열 수 없어요(손상 의심): {m}"),
            SaveError::Mismatch(m) => write!(f, "저장본 내용이 편집 중 문서와 달라요: {m}"),
        }
    }
}

/// 열린 문서 하나
pub struct HwpDoc {
    core: DocumentCore,
    source: Format,
    modified: bool,
}

impl HwpDoc {
    /// 바이트에서 문서를 연다. HWP/HWPX만 허용한다.
    pub fn open(data: &[u8]) -> Result<HwpDoc, OpenError> {
        let source = Format::detect(data).ok_or_else(|| OpenError("HWP/HWPX 형식이 아니에요".into()))?;
        let core = DocumentCore::from_bytes(data).map_err(|e| OpenError(e.to_string()))?;
        Ok(HwpDoc { core, source, modified: false })
    }

    /// 처음 열었을 때의 형식 (기본 저장 형식)
    pub fn source_format(&self) -> Format {
        self.source
    }

    pub fn page_count(&self) -> u32 {
        self.core.page_count()
    }

    pub fn is_modified(&self) -> bool {
        self.modified
    }

    /// 한 쪽을 SVG 문자열로 렌더링한다 (Quick Look·미리보기용)
    pub fn render_page_svg(&self, page: u32) -> Result<String, String> {
        self.core.render_page_svg_native(page).map_err(|e| e.to_string())
    }

    /// 전체 쪽의 텍스트를 이어 붙인다 (검증·검색용)
    pub fn full_text(&self) -> String {
        full_text_of(&self.core)
    }

    /// 구역/문단/글자 위치에 텍스트를 넣는다
    pub fn insert_text(&mut self, section: usize, para: usize, offset: usize, text: &str) -> Result<(), String> {
        self.core
            .insert_text_native(section, para, offset, text)
            .map_err(|e| e.to_string())?;
        self.modified = true;
        Ok(())
    }

    /// 지정 형식으로 직렬화한다 (검증 없음 — 내부용)
    fn serialize(&self, format: Format) -> Result<Vec<u8>, SaveError> {
        let r = match format {
            Format::Hwp => self.core.export_hwp_native(),
            Format::Hwpx => self.core.export_hwpx_native(),
        };
        r.map_err(|e| SaveError::Serialize(e.to_string()))
    }

    /// 다른 경로(예: 웹 에디터)에서 만든 저장 바이트가 이 문서와 일치하는지 검증한다.
    /// 쪽수와 문서 모델 지문(구역·문단 텍스트, 컨트롤·글자모양 개수)이 같아야 통과한다.
    /// 쪽마다 조판해 텍스트를 뽑는 방식은 수만 쪽 문서에서 수 분이 걸려 쓰지 않는다.
    pub fn verify_bytes(&self, bytes: &[u8], format: Format) -> Result<(), SaveError> {
        if Format::detect(bytes) != Some(format) {
            return Err(SaveError::Reopen(format!("{format:?} 형식 서명이 아니에요")));
        }
        let reopened = DocumentCore::from_bytes(bytes).map_err(|e| SaveError::Reopen(e.to_string()))?;
        if reopened.page_count() != self.page_count() {
            return Err(SaveError::Mismatch(format!(
                "쪽수 {} → {}",
                self.page_count(),
                reopened.page_count()
            )));
        }
        if let Some((s, p)) = first_diff(&fingerprint(&self.core), &fingerprint(&reopened)) {
            return Err(SaveError::Mismatch(format!("구역 {s} 문단 {p}부터 내용이 달라요")));
        }
        Ok(())
    }

    /// 직렬화 → 다시 열기 → 비교까지 통과한 바이트만 돌려준다.
    /// 호출 측은 이 바이트를 임시 파일에 쓴 뒤 원자적으로 교체해야 한다.
    pub fn save_verified(&self, format: Format) -> Result<Vec<u8>, SaveError> {
        let bytes = self.serialize(format)?;
        self.verify_bytes(&bytes, format)?;
        Ok(bytes)
    }
}

/// 다른 경로(웹 에디터 등)에서 만든 저장 바이트를 쓰기 전에 검사한다.
/// 1) 형식 서명이 `format`과 맞는지 2) 엔진으로 다시 열리는지
/// 3) 같은 형식으로 한 번 더 저장해도 내용이 그대로인지(직렬화 안정성)
pub fn check_bytes(bytes: &[u8], format: Format) -> Result<(), SaveError> {
    if Format::detect(bytes) != Some(format) {
        return Err(SaveError::Reopen(format!("{format:?} 형식 서명이 아니에요")));
    }
    let doc = HwpDoc::open(bytes).map_err(|e| SaveError::Reopen(e.0))?;
    doc.save_verified(format).map(|_| ())
}

/// 문단 단위 지문: (텍스트, 컨트롤 수, 글자모양 구간 수)
type ParaPrint = (String, usize, usize);

fn fingerprint(core: &DocumentCore) -> Vec<Vec<ParaPrint>> {
    core.document()
        .sections
        .iter()
        .map(|sec| {
            sec.paragraphs
                .iter()
                .map(|p| (p.text.clone(), p.controls.len(), p.char_shapes.len()))
                .collect()
        })
        .collect()
}

/// 처음 달라지는 (구역, 문단) 위치. 같으면 None.
fn first_diff(a: &[Vec<ParaPrint>], b: &[Vec<ParaPrint>]) -> Option<(usize, usize)> {
    for s in 0..a.len().max(b.len()) {
        let (pa, pb) = (a.get(s).map_or(&[][..], Vec::as_slice), b.get(s).map_or(&[][..], Vec::as_slice));
        if let Some(p) = (0..pa.len().max(pb.len())).find(|&i| pa.get(i) != pb.get(i)) {
            return Some((s, p));
        }
    }
    None
}

fn full_text_of(core: &DocumentCore) -> String {
    (0..core.page_count())
        .map(|p| core.extract_page_text_native(p).unwrap_or_default())
        .collect::<Vec<_>>()
        .join("\n")
}
