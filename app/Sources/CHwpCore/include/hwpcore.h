// hwpcore C ABI — core/src/ffi.rs 와 1:1 대응. 수정 시 양쪽을 같이 바꾼다.
#ifndef HWPCORE_H
#define HWPCORE_H
#include <stddef.h>
#include <stdint.h>

typedef struct HwpDoc HwpDoc;

#define HWP_FORMAT_SOURCE 0
#define HWP_FORMAT_HWP 1
#define HWP_FORMAT_HWPX 2

HwpDoc *hwp_open(const uint8_t *data, size_t len);
void hwp_close(HwpDoc *doc);
int64_t hwp_page_count(const HwpDoc *doc);
char *hwp_render_page_svg(const HwpDoc *doc, uint32_t page);
uint8_t *hwp_save_verified(const HwpDoc *doc, int32_t format, size_t *out_len);
void hwp_string_free(char *s);
void hwp_bytes_free(uint8_t *p, size_t len);

#endif
