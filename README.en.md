# Hanji (한지)

**A free editor for opening and editing HWP/HWPX documents on macOS**

[![CI](https://github.com/daeha76/hanji/actions/workflows/ci.yml/badge.svg)](https://github.com/daeha76/hanji/actions/workflows/ci.yml)
![status: beta](https://img.shields.io/badge/status-beta-orange)
![platform: macOS 14+](https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

[한국어](README.md)

> **⚠️ Beta.** Features change often and bugs are expected. Please work on copies of important
> documents, and report problems in [Issues](https://github.com/daeha76/hanji/issues).

HWP is the document format used across Korean government, schools and many companies.
Hanji lets you open, edit and save HWP files on a Mac without Windows or a paid service,
with a focus on keeping the **familiar Hancom keyboard shortcuts**.

<!-- Screenshot / demo GIF: add docs/images/screenshot.png and uncomment -->
<!-- ![Hanji](docs/images/screenshot.png) -->

## Features

- **Open, edit and save HWP and HWPX** in their original format. Saved bytes are re-opened and verified before writing, and a `.orig` copy of the original is kept on the first save, in the app's own folder (File → "원본 백업 폴더 열기").
- **Hancom shortcuts**: matching Hancom Office (Windows) shortcuts and editing behavior. See [docs/hancom-shortcuts.md](docs/hancom-shortcuts.md) (Korean).
- **Offline**: your documents never leave your Mac.
- **Quick Look** preview in Finder.

## Install

Download the signed and notarized `Hanji-<version>.dmg` from [Releases](https://github.com/daeha76/hanji/releases/latest), open it and drag Hanji to Applications (macOS 14+).
The Mac App Store version is in review and a Homebrew cask is coming. You can also [build from source](#build-from-source).

## How it is built

Hanji is an independent project that **uses** the open-source HWP engine **[rhwp](https://github.com/edwardkim/rhwp)** (MIT, Edward Kim).
It does not fork rhwp; it pins a release (v0.9.2), applies its own patches (`web/patches/`) at build time, and wraps it in a native macOS app.
See [NOTICE.md](NOTICE.md) for details. Many thanks to the rhwp contributors.

## Roadmap

| Stage | Scope | Status |
|---|---|---|
| 1 | Reliable HWP/HWPX editing on macOS (no hangs, Hancom shortcuts) | In progress (beta) |
| 2 | Signed/notarized dmg (done), Mac App Store (in review), Homebrew, auto-update | In progress |
| 3 | **Document generation API** so other programs can create HWP documents easily (library, CLI) | Planned |
| 4 | Windows version | Planned |
| Long term | Spreadsheets and presentations | Idea |

## Build from source

Requires macOS 14+ (Apple Silicon), Xcode, Rust, Node.js and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
web/build.sh
cd app && xcodegen && xcodebuild -project OpenHWP.xcodeproj -scheme OpenHWP -configuration Release build
```

Tests:

```bash
cd core && cargo test
cd core && cargo build --release && cd ../app/HwpKit && swift test
```

## Contributing

Bug reports, "this behaves differently from Hancom" reports, docs and code are all welcome.
Please read [CONTRIBUTING.md](CONTRIBUTING.md) (Korean and English are both fine in issues and PRs),
the [Code of Conduct](CODE_OF_CONDUCT.md), and report security issues privately via [SECURITY.md](SECURITY.md).

This project is maintained by [@daeha76](https://github.com/daeha76) and developed with help from
[Claude](https://claude.ai) (Anthropic). AI-assisted commits carry a `Co-Authored-By` line, and every change goes through tests and automated review.

Please use the "Hanji" name only to refer to this project; if you redistribute a fork, use a different name.

## Trademarks

"Hangul", "Hancom", "HWP" and "HWPX" are registered trademarks of Hancom Inc.
Hanji is not affiliated with, endorsed or sponsored by Hancom Inc.

## License

[MIT](LICENSE). Third-party notices: [NOTICE.md](NOTICE.md).
