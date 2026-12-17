// hwpcore C ABI — core/src/ffi.rs 와 1:1 대응. 수정 시 양쪽을 같이 바꾼다.
#ifndef HWPCORE_H
#define HWPCORE_H
#include <stddef.h>
#include <stdint.h>

typedef struct HwpDoc HwpDoc;

#define HWP_FORMAT_SOURCE 0
#define HWP_FORMAT_HWP 1
#define HWP_FORMAT_HWPX 2

/* hwp_save_verified 의 out_err 사유 코드 */
#define HWP_OK 0
#define HWP_ERR_ARGUMENT 1
#define HWP_ERR_SERIALIZE 2
#define HWP_ERR_REOPEN 3
#define HWP_ERR_MISMATCH 4
#define HWP_ERR_PANIC 5

HwpDoc *hwp_open(const uint8_t *data, size_t len);
void hwp_close(HwpDoc *doc);
int64_t hwp_page_count(const HwpDoc *doc);
char *hwp_render_page_svg(const HwpDoc *doc, uint32_t page);
uint8_t *hwp_save_verified(const HwpDoc *doc, int32_t format, size_t *out_len, int32_t *out_err);
int32_t hwp_check_bytes(const uint8_t *data, size_t len, int32_t format);
/* 본문 텍스트(UTF-8, NUL 없음). max_bytes 0 = 제한 없음. hwp_bytes_free 로 해제. Spotlight 색인용 */
uint8_t *hwp_extract_text(const uint8_t *data, size_t len, size_t max_bytes, size_t *out_len);
void hwp_string_free(char *s);
void hwp_bytes_free(uint8_t *p, size_t len);

#endif
