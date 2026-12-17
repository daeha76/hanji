//! Swift에서 부를 C ABI.
//!
//! 규칙: 모든 함수는 panic을 경계 밖으로 내보내지 않는다(catch_unwind).
//! 문자열·바이트는 Rust가 할당하고, 반드시 대응하는 *_free로 돌려준다.

use crate::{Format, HwpDoc, SaveError};
use std::ffi::{c_char, CString};
use std::panic::{catch_unwind, AssertUnwindSafe};
use std::ptr;

/// 열었을 때의 형식 그대로 저장
pub const HWP_FORMAT_SOURCE: i32 = 0;
pub const HWP_FORMAT_HWP: i32 = 1;
pub const HWP_FORMAT_HWPX: i32 = 2;

/// 저장 실패 사유 코드 (out_err)
pub const HWP_OK: i32 = 0;
pub const HWP_ERR_ARGUMENT: i32 = 1;
pub const HWP_ERR_SERIALIZE: i32 = 2;
pub const HWP_ERR_REOPEN: i32 = 3;
pub const HWP_ERR_MISMATCH: i32 = 4;
pub const HWP_ERR_PANIC: i32 = 5;

fn guard<T>(fallback: T, f: impl FnOnce() -> T) -> T {
    catch_unwind(AssertUnwindSafe(f)).unwrap_or(fallback)
}

fn pick_format(doc: &HwpDoc, code: i32) -> Option<Format> {
    match code {
        HWP_FORMAT_SOURCE => Some(doc.source_format()),
        HWP_FORMAT_HWP => Some(Format::Hwp),
        HWP_FORMAT_HWPX => Some(Format::Hwpx),
        _ => None,
    }
}

/// 문서를 연다. 실패하면 NULL.
///
/// # Safety
/// `data`는 `len` 바이트 이상 읽을 수 있는 포인터여야 한다.
#[no_mangle]
pub unsafe extern "C" fn hwp_open(data: *const u8, len: usize) -> *mut HwpDoc {
    if data.is_null() || len == 0 {
        return ptr::null_mut();
    }
    let bytes = std::slice::from_raw_parts(data, len);
    guard(ptr::null_mut(), || match HwpDoc::open(bytes) {
        Ok(doc) => Box::into_raw(Box::new(doc)),
        Err(_) => ptr::null_mut(),
    })
}

/// # Safety
/// `doc`은 hwp_open이 돌려준 핸들이거나 NULL이어야 한다. 두 번 닫으면 안 된다.
#[no_mangle]
pub unsafe extern "C" fn hwp_close(doc: *mut HwpDoc) {
    if !doc.is_null() {
        drop(Box::from_raw(doc));
    }
}

/// 쪽수. 핸들이 NULL이면 -1.
///
/// # Safety
/// `doc`은 유효한 핸들이거나 NULL.
#[no_mangle]
pub unsafe extern "C" fn hwp_page_count(doc: *const HwpDoc) -> i64 {
    match doc.as_ref() {
        Some(d) => guard(-1, || d.page_count() as i64),
        None => -1,
    }
}

/// 한 쪽을 SVG(UTF-8, NUL 종료)로. 실패하면 NULL. hwp_string_free로 해제.
///
/// # Safety
/// `doc`은 유효한 핸들이거나 NULL.
#[no_mangle]
pub unsafe extern "C" fn hwp_render_page_svg(doc: *const HwpDoc, page: u32) -> *mut c_char {
    let Some(d) = doc.as_ref() else { return ptr::null_mut() };
    guard(ptr::null_mut(), || {
        d.render_page_svg(page)
            .ok()
            .and_then(|s| CString::new(s).ok())
            .map_or(ptr::null_mut(), CString::into_raw)
    })
}

/// 검증 저장. 성공하면 바이트 포인터와 `out_len`, 실패하면 NULL.
/// `out_err`(NULL 허용)에 HWP_OK 또는 HWP_ERR_* 사유 코드를 쓴다.
/// hwp_bytes_free(ptr, len)으로 해제.
///
/// # Safety
/// `doc`은 유효한 핸들, `out_len`은 쓸 수 있는 포인터, `out_err`는 쓸 수 있는 포인터이거나 NULL.
#[no_mangle]
pub unsafe extern "C" fn hwp_save_verified(
    doc: *const HwpDoc,
    format: i32,
    out_len: *mut usize,
    out_err: *mut i32,
) -> *mut u8 {
    let set_err = |code: i32| {
        if !out_err.is_null() {
            *out_err = code;
        }
    };
    let (Some(d), false) = (doc.as_ref(), out_len.is_null()) else {
        set_err(HWP_ERR_ARGUMENT);
        return ptr::null_mut();
    };
    let Some(fmt) = pick_format(d, format) else {
        set_err(HWP_ERR_ARGUMENT);
        return ptr::null_mut();
    };
    match catch_unwind(AssertUnwindSafe(|| d.save_verified(fmt))) {
        Ok(Ok(bytes)) => {
            let boxed = bytes.into_boxed_slice();
            *out_len = boxed.len();
            set_err(HWP_OK);
            Box::into_raw(boxed) as *mut u8
        }
        Ok(Err(e)) => {
            set_err(match e {
                SaveError::Serialize(_) => HWP_ERR_SERIALIZE,
                SaveError::Reopen(_) => HWP_ERR_REOPEN,
                SaveError::Mismatch(_) => HWP_ERR_MISMATCH,
            });
            ptr::null_mut()
        }
        Err(_) => {
            set_err(HWP_ERR_PANIC);
            ptr::null_mut()
        }
    }
}

/// 외부에서 만든 저장 바이트 검사 (crate::check_bytes). HWP_OK 또는 HWP_ERR_* 반환.
/// `format`은 HWP_FORMAT_HWP 또는 HWP_FORMAT_HWPX만 허용.
///
/// # Safety
/// `data`는 `len` 바이트 이상 읽을 수 있는 포인터이거나 NULL.
#[no_mangle]
pub unsafe extern "C" fn hwp_check_bytes(data: *const u8, len: usize, format: i32) -> i32 {
    let fmt = match format {
        HWP_FORMAT_HWP => Format::Hwp,
        HWP_FORMAT_HWPX => Format::Hwpx,
        _ => return HWP_ERR_ARGUMENT,
    };
    if data.is_null() || len == 0 {
        return HWP_ERR_ARGUMENT;
    }
    let bytes = std::slice::from_raw_parts(data, len);
    match catch_unwind(AssertUnwindSafe(|| crate::check_bytes(bytes, fmt))) {
        Ok(Ok(())) => HWP_OK,
        Ok(Err(SaveError::Serialize(_))) => HWP_ERR_SERIALIZE,
        Ok(Err(SaveError::Reopen(_))) => HWP_ERR_REOPEN,
        Ok(Err(SaveError::Mismatch(_))) => HWP_ERR_MISMATCH,
        Err(_) => HWP_ERR_PANIC,
    }
}

/// 문서 바이트에서 본문 텍스트(UTF-8, NUL 없음)를 뽑는다. Spotlight 색인용.
/// `max_bytes`(0이면 제한 없음)를 넘으면 글자 경계에서 자른다. 실패하거나 글자가 없으면 NULL.
/// hwp_bytes_free(ptr, *out_len)으로 해제.
///
/// # Safety
/// `data`는 `len` 바이트 이상 읽을 수 있는 포인터이거나 NULL, `out_len`은 쓸 수 있는 포인터.
#[no_mangle]
pub unsafe extern "C" fn hwp_extract_text(data: *const u8, len: usize, max_bytes: usize, out_len: *mut usize) -> *mut u8 {
    if out_len.is_null() {
        return ptr::null_mut();
    }
    *out_len = 0;
    if data.is_null() || len == 0 {
        return ptr::null_mut();
    }
    let bytes = std::slice::from_raw_parts(data, len);
    let text = guard(None, || HwpDoc::open(bytes).ok().map(|doc| doc.full_text()));
    let Some(mut text) = text else { return ptr::null_mut() };
    if max_bytes > 0 && text.len() > max_bytes {
        let mut cut = max_bytes;
        while !text.is_char_boundary(cut) {
            cut -= 1;
        }
        text.truncate(cut);
    }
    if text.trim().is_empty() {
        return ptr::null_mut();
    }
    let boxed = text.into_bytes().into_boxed_slice();
    *out_len = boxed.len();
    Box::into_raw(boxed) as *mut u8
}

/// # Safety
/// hwp_render_page_svg가 돌려준 포인터이거나 NULL.
#[no_mangle]
pub unsafe extern "C" fn hwp_string_free(s: *mut c_char) {
    if !s.is_null() {
        drop(CString::from_raw(s));
    }
}

/// # Safety
/// hwp_save_verified·hwp_extract_text가 돌려준 포인터와 그때의 길이이거나 NULL.
#[no_mangle]
pub unsafe extern "C" fn hwp_bytes_free(p: *mut u8, len: usize) {
    if !p.is_null() {
        drop(Box::from_raw(ptr::slice_from_raw_parts_mut(p, len)));
    }
}
