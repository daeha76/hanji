//! 파일 형식 판별 (확장자가 아니라 내용의 매직 바이트로 판단)

/// 저장/열기 형식
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Format {
    /// HWP 5.x 바이너리 (OLE 복합 문서, CFB)
    Hwp,
    /// HWPX (ZIP + XML, KS X 6101)
    Hwpx,
}

const CFB_MAGIC: [u8; 8] = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
const ZIP_MAGIC: [u8; 4] = [b'P', b'K', 0x03, 0x04];

impl Format {
    /// 바이트 앞부분으로 형식을 판별한다. 모르는 형식이면 None.
    pub fn detect(data: &[u8]) -> Option<Format> {
        if data.starts_with(&CFB_MAGIC) {
            Some(Format::Hwp)
        } else if data.starts_with(&ZIP_MAGIC) {
            Some(Format::Hwpx)
        } else {
            None
        }
    }
}
