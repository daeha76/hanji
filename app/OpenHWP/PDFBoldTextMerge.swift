// 굵은 글씨를 두 번 그린 PDF 쪽을 한 번 그리기로 합친다. PDF에서 굵은 글씨를 복사하면 "가가나나"처럼 겹쳐 나오던 문제.
// 비유: 같은 글자를 도장 두 번 찍어 굵게 보이게 했더니, 복사기가 도장 자국을 두 번 읽는다. 한 번 찍고 테두리만 두껍게 바꾼다.
//
// 원인(WebKit이 쪽 SVG를 PDF로 바꿀 때)
//  - 한컴식 가짜 굵게(stroke 있는 <text>): 글자를 칠하기(fill)로 한 번, 테두리(1 Tr)로 한 번 더 쓴다.
//  - 굵은 면이 없는 글꼴의 font-weight=bold: 글자를 칠하기로 두 번(살짝 오른쪽으로 비켜) 쓴다.
//  두 번째 글자도 텍스트라서 미리보기·PDFKit 복사에 그대로 나온다.
//
// 고치는 방법: 쪽 콘텐츠 스트림에서 그런 짝을 찾아 "칠하고 테두리까지(2 Tr)" 한 번으로 바꾼다(Chrome의 PDF와 같은 방식).
// 그리는 모양은 거의 같고, 글자는 한 번만 남는다. 해석하지 못한 구조는 손대지 않고 원래 PDF를 그대로 돌려준다.
// 바꾼 스트림은 PDF 덧붙이기 갱신(incremental update)으로 붙여서 원래 객체 위치(xref)를 건드리지 않는다.
import Foundation

enum PDFBoldTextMerge {
    /// 쪽 하나짜리 PDF(WebKit 출력)를 받아 굵은 글씨 짝을 합친 PDF를 돌려준다. 바꿀 것이 없거나 해석 실패면 원본 그대로.
    static func apply(to pdf: Data) -> Data {
        guard let bytes = String(data: pdf, encoding: .isoLatin1),
              let contents = firstMatch(#"/Contents (\d+) 0 R"#, in: bytes), let objectNumber = Int(contents[1]),
              let stream = locateStream(objectNumber, in: bytes, data: pdf),
              let inflated = inflate(stream.payload, compressed: stream.isFlate),
              let content = String(data: inflated, encoding: .isoLatin1)
        else { return pdf }
        let (merged, changes) = mergeContent(content)
        guard changes > 0, let mergedData = merged.data(using: .isoLatin1),
              let update = incrementalUpdate(original: bytes, objectNumber: objectNumber, stream: mergedData)
        else { return pdf }
        return pdf + update
    }

    // MARK: 콘텐츠 스트림

    /// 텍스트 덩어리(q … cm BT … ET Q)와 그 사이 연산을 차례로 보며 굵게 짝을 합친다. 바꾼 짝 수를 함께 돌려준다.
    static func mergeContent(_ content: String) -> (String, Int) {
        let pattern = try! NSRegularExpression(pattern: #"q\s[-0-9.\s]+?\scm\sBT\s.*?\sET\sQ(?=\s|$)"#, options: [.dotMatchesLineSeparators])
        let ns = content as NSString
        let blocks = pattern.matches(in: content, range: NSRange(location: 0, length: ns.length)).map(\.range)
        guard blocks.count >= 2 else { return (content, 0) }

        var out = ""
        var cursor = 0          // 아직 내보내지 않은 첫 위치
        var changes = 0
        var index = 0
        while index < blocks.count {
            let a = blocks[index]
            guard index + 1 < blocks.count else { break }
            let b = blocks[index + 1]
            let first = ns.substring(with: a)
            let second = ns.substring(with: b)
            let between = ns.substring(with: NSRange(location: a.upperBound, length: b.location - a.upperBound))
            let before = ns.substring(with: NSRange(location: cursor, length: a.location - cursor))

            if squeeze(first) == squeeze(second), let state = strokeState(between) {
                // 테두리 짝: 테두리 상태를 먼저 걸고 칠하기+테두리(2 Tr)로 한 번. 이후 연산이 기대하는 1 Tr은 되돌려 둔다.
                out += before + state + " 2 Tr\n" + first + "\n1 Tr"
                cursor = b.upperBound
                changes += 1
                index += 2
                continue
            }
            if between.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               let offset = syntheticBoldOffset(first, second) {
                // 비켜 찍은 짝: 칠하는 색을 테두리 색으로 써서 비킨 만큼의 굵기로 테두리를 두른다.
                let color = strokeColor(fromFillIn: ns.substring(to: a.location))
                out += before + "q " + color + " " + format(offset) + " w 0 J 0 j 2 Tr\n" + first + "\nQ"
                cursor = b.upperBound
                changes += 1
                index += 2
                continue
            }
            index += 1
        }
        out += ns.substring(from: cursor)
        return (out, changes)
    }

    /// 두 덩어리 사이가 "테두리 상태 설정 + 1 Tr" 뿐이면 1 Tr을 뺀 상태 연산을 돌려준다.
    static func strokeState(_ between: String) -> String? {
        let trimmed = squeeze(between)
        guard trimmed.hasSuffix(" 1 Tr") || trimmed == "1 Tr" else { return nil }
        let state = String(trimmed.dropLast(4)).trimmingCharacters(in: .whitespacesAndNewlines)
        // 그리기 연산(칠하기·선·이미지·텍스트)이 끼어 있으면 짝이 아니다
        let allowed = Set(["CS", "SC", "SCN", "G", "RG", "K", "w", "M", "J", "j", "d", "gs", "ri", "i"])
        let tokens = state.split(whereSeparator: { $0 == " " || $0 == "\n" || $0 == "\r" })
        for token in tokens {
            if token.first == "/" || token.first == "[" || token.last == "]" || Double(token) != nil { continue }
            if !allowed.contains(String(token)) { return nil }
        }
        return state
    }

    /// 두 덩어리가 글자 위치(Tm의 x)만 조금 다르면 그 차이를 돌려준다.
    static func syntheticBoldOffset(_ a: String, _ b: String) -> Double? {
        let tm = try! NSRegularExpression(pattern: #"([-0-9.]+)\s+([-0-9.]+)\s+([-0-9.]+)\s+([-0-9.]+)\s+([-0-9.]+)\s+([-0-9.]+)\s+Tm"#)
        func split(_ s: String) -> (String, [Double])? {
            let ns = s as NSString
            let found = tm.matches(in: s, range: NSRange(location: 0, length: ns.length))
            guard found.count == 1, let m = found.first else { return nil }
            let numbers = (1...6).compactMap { Double(ns.substring(with: m.range(at: $0))) }
            guard numbers.count == 6 else { return nil }
            return (ns.replacingCharacters(in: m.range, with: "#Tm#"), numbers)
        }
        guard let (restA, ma) = split(a), let (restB, mb) = split(b), squeeze(restA) == squeeze(restB),
              ma[0...3] == mb[0...3], ma[5] == mb[5] else { return nil }
        let size = max(abs(ma[0]), abs(ma[3]))
        let dx = abs(mb[4] - ma[4])
        guard size > 0, dx > 0, dx <= size * 0.1 else { return nil }
        return dx
    }

    /// 덩어리 앞에서 마지막으로 정한 칠하기 색을 같은 테두리 색 연산으로 바꾼다(못 찾으면 검정).
    static func strokeColor(fromFillIn prefix: String) -> String {
        let patterns = [
            #"(?<![0-9.])((?:[-0-9.]+\s+)+)scn?\b"#, #"((?:[-0-9.]+\s+){3})rg\b"#, #"(?<![0-9.])([-0-9.]+\s+)g\b"#,
            #"((?:[-0-9.]+\s+){4})k\b"#,
        ]
        var best: (location: Int, value: String)?
        let ns = prefix as NSString
        for (kind, pattern) in patterns.enumerated() {
            let regex = try! NSRegularExpression(pattern: pattern)
            guard let m = regex.matches(in: prefix, range: NSRange(location: 0, length: ns.length)).last else { continue }
            let value: String
            switch kind {
            case 0:
                // sc는 앞서 cs로 정한 색 공간의 값이다. 같은 색 공간을 테두리(CS)에도 건다.
                let space = (try! NSRegularExpression(pattern: #"(/[A-Za-z0-9]+)\s+cs\b"#))
                    .matches(in: prefix, range: NSRange(location: 0, length: m.range.location)).last
                    .map { ns.substring(with: $0.range(at: 1)) + " CS " } ?? ""
                value = space + squeeze(ns.substring(with: m.range(at: 1))) + " SC"
            case 1: value = squeeze(ns.substring(with: m.range(at: 1))) + " RG"
            case 2: value = squeeze(ns.substring(with: m.range(at: 1))) + " G"
            default: value = squeeze(ns.substring(with: m.range(at: 1))) + " K"
            }
            if best == nil || m.range.location > best!.location { best = (m.range.location, value) }
        }
        return best?.value ?? "0 G"
    }

    /// 줄바꿈·연속 공백을 공백 하나로(CoreGraphics는 콘텐츠를 80자 남짓에서 줄을 바꾼다)
    static func squeeze(_ s: String) -> String {
        s.split(whereSeparator: { $0 == " " || $0 == "\n" || $0 == "\r" }).joined(separator: " ")
    }

    private static func format(_ value: Double) -> String { String(format: "%.4f", value) }

    // MARK: PDF 파일 구조

    struct Stream { let payload: Data; let isFlate: Bool }

    /// "N 0 obj << … >> stream … endstream"에서 스트림 본문을 꺼낸다(/Length가 숫자일 때만).
    static func locateStream(_ number: Int, in bytes: String, data: Data) -> Stream? {
        guard let m = firstMatch(#"(?:^|[\r\n])\#(number) 0 obj\s*<<(.*?)>>\s*stream\r?\n"#, in: bytes, ranges: true),
              let dict = m.first.map({ _ in m[1] }),
              let lengthMatch = firstMatch(#"/Length (\d+)(?! \d+ R)"#, in: dict), let length = Int(lengthMatch[1]),
              let start = m.last.flatMap(Int.init)
        else { return nil }
        guard start + length <= data.count else { return nil }
        return Stream(payload: data.subdata(in: start..<start + length), isFlate: dict.contains("/FlateDecode"))
    }

    /// zlib 스트림 풀기(앞 2바이트 머리, 끝 4바이트 검사합을 떼고 deflate로 푼다)
    static func inflate(_ payload: Data, compressed: Bool) -> Data? {
        guard compressed else { return payload }
        guard payload.count > 6 else { return nil }
        return try? (payload.subdata(in: 2..<payload.count - 4) as NSData).decompressed(using: .zlib) as Data
    }

    /// 바꾼 콘텐츠 스트림 객체 하나를 덧붙이는 갱신 부분(객체 + xref + trailer)을 만든다.
    static func incrementalUpdate(original bytes: String, objectNumber: Int, stream: Data) -> Data? {
        guard let startxref = allMatches(#"startxref\s+(\d+)"#, in: bytes).last.flatMap({ Int($0[1]) }),
              let trailer = allMatches(#"trailer\s*<<(.*?)>>\s*startxref"#, in: bytes).last?[1],
              let size = firstMatch(#"/Size (\d+)"#, in: trailer)?[1],
              let root = firstMatch(#"/Root \d+ \d+ R"#, in: trailer)?[0]
        else { return nil }
        // 고전 xref 표만 다룬다(xref 스트림이면 손대지 않는다)
        let total = (bytes as NSString).length
        guard startxref < total,
              (bytes as NSString).substring(with: NSRange(location: startxref, length: min(4, total - startxref))) == "xref" else { return nil }
        let info = firstMatch(#"/Info \d+ \d+ R"#, in: trailer)?[0].appending(" ") ?? ""
        var head = Data("\n".utf8)
        let objectOffset = total + head.count
        head += Data("\(objectNumber) 0 obj\n<< /Length \(stream.count) >>\nstream\n".utf8)
        head += stream
        head += Data("\nendstream\nendobj\n".utf8)
        let xrefOffset = total + head.count
        let entry = String(format: "%010d 00000 n \n", objectOffset)
        head += Data("xref\n\(objectNumber) 1\n\(entry)trailer\n<< /Size \(size) \(root) \(info)/Prev \(startxref) >>\nstartxref\n\(xrefOffset)\n%%EOF\n".utf8)
        return head
    }

    // MARK: 정규식 도우미

    // isoLatin1로 읽은 문자열은 바이트 하나가 UTF-16 단위 하나라서 NSString 위치가 곧 바이트 위치다.

    /// 첫 일치의 묶음 문자열들. ranges면 마지막 원소에 일치 끝 위치(문자 단위)를 더한다.
    private static func firstMatch(_ pattern: String, in text: String, ranges: Bool = false) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return nil }
        let ns = text as NSString
        guard let m = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) else { return nil }
        var groups = (0..<m.numberOfRanges).map { m.range(at: $0).location == NSNotFound ? "" : ns.substring(with: m.range(at: $0)) }
        if ranges { groups.append(String(m.range.upperBound)) }
        return groups
    }

    private static func allMatches(_ pattern: String, in text: String) -> [[String]] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return [] }
        let ns = text as NSString
        return regex.matches(in: text, range: NSRange(location: 0, length: ns.length)).map { m in
            (0..<m.numberOfRanges).map { m.range(at: $0).location == NSNotFound ? "" : ns.substring(with: m.range(at: $0)) }
        }
    }
}
