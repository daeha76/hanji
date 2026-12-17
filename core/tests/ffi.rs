// C ABI 경계 테스트: 널 포인터·잘못된 입력에서 크래시 없이 에러 코드 반환
use hwpcore::ffi::*;
use std::ptr;

#[test]
fn 널_입력은_널_핸들() {
    unsafe {
        assert!(hwp_open(ptr::null(), 0).is_null());
        assert_eq!(hwp_page_count(ptr::null()), -1);
        let (mut len, mut err) = (0usize, -1i32);
        assert!(hwp_save_verified(ptr::null(), HWP_FORMAT_SOURCE, &mut len, &mut err).is_null());
        assert_eq!(err, HWP_ERR_ARGUMENT);
        hwp_close(ptr::null_mut()); // 크래시 없어야 함
        hwp_string_free(ptr::null_mut());
        hwp_bytes_free(ptr::null_mut(), 0);
    }
}

#[test]
fn 열기_렌더_저장_왕복() {
    let data = std::fs::read(format!("{}/tests/fixtures/sample1.hwpx", env!("CARGO_MANIFEST_DIR"))).unwrap();
    unsafe {
        let h = hwp_open(data.as_ptr(), data.len());
        assert!(!h.is_null());
        assert!(hwp_page_count(h) >= 1);
        let svg = hwp_render_page_svg(h, 0);
        assert!(!svg.is_null());
        hwp_string_free(svg);
        let (mut len, mut err) = (0usize, -1i32);
        let out = hwp_save_verified(h, HWP_FORMAT_SOURCE, &mut len, &mut err);
        assert!(!out.is_null() && len > 0);
        assert_eq!(err, HWP_OK);
        // 잘못된 형식 코드는 인자 오류
        assert!(hwp_save_verified(h, 99, &mut len, &mut err).is_null());
        assert_eq!(err, HWP_ERR_ARGUMENT);
        hwp_bytes_free(out, len);
        hwp_close(h);
    }
}

#[test]
fn 바이트_검사_ffi() {
    let data = std::fs::read(format!("{}/tests/fixtures/blank.hwp", env!("CARGO_MANIFEST_DIR"))).unwrap();
    unsafe {
        assert_eq!(hwp_check_bytes(data.as_ptr(), data.len(), HWP_FORMAT_HWP), HWP_OK);
        assert_eq!(hwp_check_bytes(data.as_ptr(), data.len(), HWP_FORMAT_HWPX), HWP_ERR_REOPEN);
        assert_eq!(hwp_check_bytes(ptr::null(), 0, HWP_FORMAT_HWP), HWP_ERR_ARGUMENT);
        assert_eq!(hwp_check_bytes(data.as_ptr(), data.len(), HWP_FORMAT_SOURCE), HWP_ERR_ARGUMENT);
    }
}

#[test]
fn 텍스트_뽑기_ffi() {
    let data = std::fs::read(format!("{}/tests/fixtures/sample1.hwpx", env!("CARGO_MANIFEST_DIR"))).unwrap();
    unsafe {
        let mut len = 99usize;
        assert!(hwp_extract_text(ptr::null(), 0, 0, &mut len).is_null());
        assert_eq!(len, 0);
        assert!(hwp_extract_text(data.as_ptr(), data.len(), 0, ptr::null_mut()).is_null());
        // 문서가 아닌 바이트는 NULL
        let junk = b"not a document";
        assert!(hwp_extract_text(junk.as_ptr(), junk.len(), 0, &mut len).is_null());
        // 전체 텍스트
        let p = hwp_extract_text(data.as_ptr(), data.len(), 0, &mut len);
        assert!(!p.is_null() && len > 0);
        let text = std::str::from_utf8(std::slice::from_raw_parts(p, len)).unwrap().to_string();
        assert!(text.contains("수학"), "본문: {text}");
        hwp_bytes_free(p, len);
        // 상한: 글자 경계에서 자른다(한글 3바이트 중간에서 자르지 않음)
        let mut short = 0usize;
        let q = hwp_extract_text(data.as_ptr(), data.len(), 4, &mut short);
        assert!(!q.is_null() && short <= 4);
        assert!(std::str::from_utf8(std::slice::from_raw_parts(q, short)).is_ok());
        hwp_bytes_free(q, short);
    }
}
