// Spotlight 가져오기(mdimporter): HWP·HWPX 본문을 Spotlight가 찾을 수 있게 넘겨준다.
// 비유: 도서관 사서(Spotlight)가 책(문서)을 펼치지 못하니, 목차와 본문을 옮겨 적어 건네는 일.
//
// CFPlugIn 구조, 파일을 안전하게 읽는 방식(일반 파일만·크기 상한·읽는 중 바뀌면 거부), 실패해도 이전 본문을
// 지우는 계약은 알한글(alhangeul-macos, MIT, Copyright (c) 2025-2026 Taegyu Lee)의
// Sources/SpotlightImporter/Importer.m에서 가져와 한지 코어(hwp_extract_text)에 맞게 C로 옮겼다. 출처: NOTICE.md
#include <CoreFoundation/CoreFoundation.h>
#include <CoreFoundation/CFPlugInCOM.h>
#include <CoreServices/CoreServices.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <unistd.h>
#include "hwpcore.h"

// 너무 큰 파일은 읽지 않는다(색인이 오래 걸리고 메모리를 많이 쓴다)
#define MAX_INPUT_BYTES (64u * 1024u * 1024u)
// Spotlight에 넘기는 본문 상한(검색에는 앞부분이면 충분하다)
#define MAX_TEXT_BYTES (2u * 1024u * 1024u)

// Info.plist CFPlugInFactories 의 키와 같아야 한다
static CFUUIDRef FactoryID(void) {
    return CFUUIDGetConstantUUIDWithBytes(NULL,
        0x7F, 0x96, 0x31, 0x3F, 0x41, 0x05, 0x46, 0x2C, 0xAD, 0xD7, 0x29, 0x0C, 0x41, 0xA4, 0xF6, 0x04);
}

typedef struct {
    MDImporterInterfaceStruct *interface;
    atomic_uint references;
} Importer;

static ULONG AddRef(void *thisInstance) {
    Importer *instance = thisInstance;
    return atomic_fetch_add_explicit(&instance->references, 1, memory_order_relaxed) + 1;
}

static ULONG Release(void *thisInstance) {
    Importer *instance = thisInstance;
    unsigned int previous = atomic_fetch_sub_explicit(&instance->references, 1, memory_order_acq_rel);
    if (previous == 1) {
        CFPlugInRemoveInstanceForFactory(FactoryID());
        free(instance);
    }
    return previous - 1;
}

static HRESULT QueryInterface(void *thisInstance, REFIID iid, LPVOID *output) {
    if (!output) return E_POINTER;
    *output = NULL;
    CFUUIDRef requested = CFUUIDCreateFromUUIDBytes(NULL, iid);
    Boolean supported = requested && (CFEqual(requested, kMDImporterInterfaceID) || CFEqual(requested, IUnknownUUID));
    if (requested) CFRelease(requested);
    if (!supported) return E_NOINTERFACE;
    AddRef(thisInstance);
    *output = thisInstance;
    return S_OK;
}

// 일반 파일만, 상한 크기까지만 읽는다. 링크·특수 파일·읽는 중 바뀐 파일은 거부한다.
static uint8_t *ReadDocument(CFStringRef path, size_t *length) {
    *length = 0;
    char filename[PATH_MAX];
    if (!CFStringGetFileSystemRepresentation(path, filename, sizeof(filename))) return NULL;
    int fd = open(filename, O_RDONLY | O_CLOEXEC | O_NONBLOCK | O_NOFOLLOW);
    if (fd < 0) return NULL;
    struct stat before, after;
    uint8_t *bytes = NULL;
    if (fstat(fd, &before) != 0 || !S_ISREG(before.st_mode) || before.st_size <= 0 ||
        (uint64_t)before.st_size > MAX_INPUT_BYTES) goto finish;
    size_t expected = (size_t)before.st_size;
    bytes = malloc(expected);
    if (!bytes) goto finish;
    size_t count = 0;
    while (count < expected) {
        ssize_t amount = read(fd, bytes + count, expected - count);
        if (amount < 0 && errno == EINTR) continue;
        if (amount <= 0) goto failed;
        count += (size_t)amount;
    }
    uint8_t extra;
    ssize_t more;
    do { more = read(fd, &extra, 1); } while (more < 0 && errno == EINTR);
    if (more != 0 || fstat(fd, &after) != 0 || before.st_size != after.st_size ||
        before.st_mtimespec.tv_sec != after.st_mtimespec.tv_sec ||
        before.st_mtimespec.tv_nsec != after.st_mtimespec.tv_nsec) goto failed;
    *length = count;
    goto finish;
failed:
    free(bytes);
    bytes = NULL;
finish:
    close(fd);
    return bytes;
}

static Boolean ImportData(void *thisInstance, CFMutableDictionaryRef attributes,
                          CFStringRef contentTypeUTI, CFStringRef path) {
    (void)thisInstance;
    (void)contentTypeUTI; // 확장자가 아니라 실제 바이트로 형식을 판별한다
    if (!attributes || !path || CFGetTypeID(path) != CFStringGetTypeID()) return false;
    // 다시 색인할 때 실패·빈 결과면 이전 본문을 지운다(MDImporter.h 계약)
    CFDictionarySetValue(attributes, kMDItemTextContent, kCFNull);
    CFDictionarySetValue(attributes, kMDItemKind, CFSTR("한글 문서"));
    CFURLRef url = CFURLCreateWithFileSystemPath(NULL, path, kCFURLPOSIXPathStyle, false);
    if (url) {
        CFURLRef stem = CFURLCreateCopyDeletingPathExtension(NULL, url);
        CFStringRef title = stem ? CFURLCopyLastPathComponent(stem) : NULL;
        if (title) { CFDictionarySetValue(attributes, kMDItemTitle, title); CFRelease(title); }
        if (stem) CFRelease(stem);
        CFRelease(url);
    }
    size_t inputLength = 0;
    uint8_t *input = ReadDocument(path, &inputLength);
    if (!input) return true;
    size_t outputLength = 0;
    uint8_t *output = hwp_extract_text(input, inputLength, MAX_TEXT_BYTES, &outputLength);
    free(input);
    if (output && outputLength) {
        CFStringRef text = CFStringCreateWithBytes(NULL, output, (CFIndex)outputLength, kCFStringEncodingUTF8, false);
        if (text) { CFDictionarySetValue(attributes, kMDItemTextContent, text); CFRelease(text); }
    }
    if (output) hwp_bytes_free(output, outputLength);
    return true;
}

static MDImporterInterfaceStruct Interface = {
    NULL, QueryInterface, AddRef, Release, ImportData
};

__attribute__((visibility("default")))
void *HanjiImporterFactory(CFAllocatorRef allocator, CFUUIDRef typeID) {
    (void)allocator;
    if (!typeID || !CFEqual(typeID, kMDImporterTypeID)) return NULL;
    Importer *instance = calloc(1, sizeof(Importer));
    if (!instance) return NULL;
    instance->interface = &Interface;
    atomic_init(&instance->references, 1);
    CFPlugInAddInstanceForFactory(FactoryID());
    return instance;
}
