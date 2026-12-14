// 왕복 저장 테스트: 열기 → (편집) → 같은 형식 저장 → 검증
use hwpcore::{Format, HwpDoc, SaveError};

const FIXTURES: &[&str] = &[
    "blank.hwp",
    "merging-cell.hwp",
    "changing-paragraph-text.hwp",
    "sample1.hwpx",
    "Table.hwpx",
    "SimplePolygon.hwpx",
];

fn load(name: &str) -> Vec<u8> {
    std::fs::read(format!("{}/tests/fixtures/{name}", env!("CARGO_MANIFEST_DIR"))).unwrap()
}

#[test]
fn 형식_자동_판별() {
    assert_eq!(Format::detect(&load("blank.hwp")), Some(Format::Hwp));
    assert_eq!(Format::detect(&load("sample1.hwpx")), Some(Format::Hwpx));
    assert_eq!(Format::detect(b"not a document"), None);
}

#[test]
fn 모든_샘플_열기와_첫쪽_렌더() {
    for name in FIXTURES {
        let doc = HwpDoc::open(&load(name)).unwrap_or_else(|e| panic!("{name}: {e}"));
        assert!(doc.page_count() >= 1, "{name}");
        let svg = doc.render_page_svg(0).unwrap();
        assert!(svg.contains("<svg"), "{name}");
    }
}

#[test]
fn 무편집_같은형식_검증저장은_텍스트를_보존() {
    for name in FIXTURES {
        let doc = HwpDoc::open(&load(name)).unwrap();
        let before = doc.full_text();
        let bytes = doc.save_verified(doc.source_format()).unwrap_or_else(|e| panic!("{name}: {e}"));
        assert_eq!(Format::detect(&bytes), Some(doc.source_format()), "{name}");
        assert_eq!(HwpDoc::open(&bytes).unwrap().full_text(), before, "{name}");
    }
}

#[test]
fn 편집_후_저장하면_내용이_남는다() {
    for name in FIXTURES {
        let mut doc = HwpDoc::open(&load(name)).unwrap();
        doc.insert_text(0, 0, 0, "[편집테스트]").unwrap();
        assert!(doc.is_modified());
        let bytes = doc.save_verified(doc.source_format()).unwrap();
        assert!(HwpDoc::open(&bytes).unwrap().full_text().contains("[편집테스트]"), "{name}");
    }
}

#[test]
fn 검증은_다른_문서를_거부한다() {
    let doc = HwpDoc::open(&load("merging-cell.hwp")).unwrap();
    let other = load("changing-paragraph-text.hwp");
    assert!(matches!(doc.verify_bytes(&other, Format::Hwp), Err(SaveError::Mismatch(_))));
    assert!(matches!(doc.verify_bytes(b"garbage", Format::Hwp), Err(SaveError::Reopen(_))));
}

#[test]
fn 깨진_입력은_에러로_반환() {
    assert!(HwpDoc::open(b"").is_err());
    assert!(HwpDoc::open(b"PK\x03\x04garbage").is_err());
}
