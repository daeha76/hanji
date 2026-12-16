// OpenHWP 아이콘 생성기: 1024px 원본을 그려 .icns로 묶는다.
// 앱 아이콘을 바꾸면 OpenHWP/Assets.xcassets/AppIcon.appiconset 도 다시 만든다:
//   iconutil -c iconset AppIcon.icns -o /tmp/AppIcon.iconset && cp /tmp/AppIcon.iconset/*.png ../OpenHWP/Assets.xcassets/AppIcon.appiconset/
//   swift make-icon.swift <출력 폴더>
// 앱 아이콘(AppIcon)과 문서 아이콘(HwpDoc: HWP, HwpxDoc: HWPX)을 만든다.
// 한컴 아이콘(파란색 ㅎ)과 헷갈리지 않게 청록 계열 + 종이 모양을 쓴다.
import AppKit

let out = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? ".")
let teal1 = NSColor(srgbRed: 0.05, green: 0.55, blue: 0.53, alpha: 1)
let teal2 = NSColor(srgbRed: 0.02, green: 0.33, blue: 0.40, alpha: 1)

func render(_ size: CGFloat, _ draw: (CGRect) -> Void) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw(CGRect(x: 0, y: 0, width: size, height: size))
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

/// 접힌 모서리가 있는 종이 한 장
func paper(in r: CGRect, fold: CGFloat, fill: NSColor, foldFill: NSColor) {
    let p = NSBezierPath()
    p.move(to: CGPoint(x: r.minX, y: r.minY))
    p.line(to: CGPoint(x: r.maxX, y: r.minY))
    p.line(to: CGPoint(x: r.maxX, y: r.maxY - fold))
    p.line(to: CGPoint(x: r.maxX - fold, y: r.maxY))
    p.line(to: CGPoint(x: r.minX, y: r.maxY))
    p.close()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
    shadow.shadowBlurRadius = r.width * 0.04
    shadow.shadowOffset = NSSize(width: 0, height: -r.width * 0.015)
    NSGraphicsContext.saveGraphicsState(); shadow.set(); fill.setFill(); p.fill(); NSGraphicsContext.restoreGraphicsState()
    let f = NSBezierPath()
    f.move(to: CGPoint(x: r.maxX - fold, y: r.maxY))
    f.line(to: CGPoint(x: r.maxX - fold, y: r.maxY - fold))
    f.line(to: CGPoint(x: r.maxX, y: r.maxY - fold))
    f.close()
    foldFill.setFill(); f.fill()
}

func label(_ text: String, centerX: CGFloat, y: CGFloat, size: CGFloat, color: NSColor, maxWidth: CGFloat) {
    var fontSize = size
    var attrs: [NSAttributedString.Key: Any] = [:]
    var w: CGFloat = .infinity
    while w > maxWidth {
        attrs = [.font: NSFont.systemFont(ofSize: fontSize, weight: .heavy), .foregroundColor: color, .kern: fontSize * 0.02]
        w = (text as NSString).size(withAttributes: attrs).width
        fontSize -= 2
    }
    (text as NSString).draw(at: CGPoint(x: centerX - w / 2, y: y), withAttributes: attrs)
}

/// 본문 줄(글이 적힌 느낌)
func lines(in r: CGRect, count: Int, color: NSColor) {
    color.setFill()
    let h = r.height / CGFloat(count * 2 - 1)
    for i in 0..<count {
        let w = i == count - 1 ? r.width * 0.6 : r.width
        NSBezierPath(roundedRect: CGRect(x: r.minX, y: r.maxY - h - CGFloat(i) * 2 * h, width: w, height: h),
                     xRadius: h / 2, yRadius: h / 2).fill()
    }
}

func appIcon(_ s: CGRect) {
    // macOS 아이콘 격자: 1024 안에 824 둥근 사각형
    let body = s.insetBy(dx: s.width * 100 / 1024, dy: s.width * 100 / 1024)
    let bg = NSBezierPath(roundedRect: body, xRadius: body.width * 0.225, yRadius: body.width * 0.225)
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
    shadow.shadowBlurRadius = s.width * 0.02
    shadow.shadowOffset = NSSize(width: 0, height: -s.width * 0.01)
    NSGraphicsContext.saveGraphicsState(); shadow.set(); teal2.setFill(); bg.fill(); NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: teal1, ending: teal2)!.draw(in: bg, angle: -90)

    let pw = body.width * 0.56, ph = body.width * 0.68
    let page = CGRect(x: body.midX - pw / 2, y: body.minY + body.height * 0.14, width: pw, height: ph)
    paper(in: page, fold: pw * 0.24, fill: .white, foldFill: NSColor(white: 0.82, alpha: 1))
    lines(in: CGRect(x: page.minX + pw * 0.14, y: page.maxY - ph * 0.50, width: pw * 0.50, height: ph * 0.24),
          count: 3, color: teal1.withAlphaComponent(0.35))
    label("HWP", centerX: page.midX, y: page.minY + ph * 0.10, size: pw * 0.36, color: teal2, maxWidth: pw * 0.78)
}

func docIcon(_ text: String) -> (CGRect) -> Void {
    return { s in
        let pw = s.width * 0.62, ph = s.width * 0.80
        let page = CGRect(x: s.midX - pw / 2, y: s.minY + s.height * 0.08, width: pw, height: ph)
        paper(in: page, fold: pw * 0.26, fill: .white, foldFill: NSColor(white: 0.85, alpha: 1))
        lines(in: CGRect(x: page.minX + pw * 0.14, y: page.maxY - ph * 0.52, width: pw * 0.48, height: ph * 0.26),
              count: 3, color: NSColor(white: 0.75, alpha: 1))
        let band = CGRect(x: page.minX, y: page.minY + ph * 0.10, width: pw, height: ph * 0.20)
        NSGradient(starting: teal1, ending: teal2)!.draw(in: band, angle: -90)
        label(text, centerX: band.midX, y: band.minY + band.height * 0.13, size: band.height * 0.70,
              color: .white, maxWidth: pw * 0.80)
    }
}

func writeIcns(name: String, draw: @escaping (CGRect) -> Void) throws {
    let set = out.appendingPathComponent("\(name).iconset")
    try? FileManager.default.removeItem(at: set)
    try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
    for base in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let px = CGFloat(base * scale)
            let png = render(px, draw).representation(using: .png, properties: [:])!
            let suffix = scale == 2 ? "@2x" : ""
            try png.write(to: set.appendingPathComponent("icon_\(base)x\(base)\(suffix).png"))
        }
    }
    try render(1024, draw).representation(using: .png, properties: [:])!
        .write(to: out.appendingPathComponent("\(name)-preview.png"))
}

try writeIcns(name: "AppIcon", draw: appIcon)
try writeIcns(name: "HwpDoc", draw: docIcon("HWP"))
try writeIcns(name: "HwpxDoc", draw: docIcon("HWPX"))
print("ok")
