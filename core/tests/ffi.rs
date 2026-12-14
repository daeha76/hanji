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
