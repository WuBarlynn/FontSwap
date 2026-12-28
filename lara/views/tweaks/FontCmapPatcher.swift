//
//  FontCmapPatcher.swift
//  FontSwap
//  Adds missing whitespace codepoints (NBSP, narrow NBSP, en/em spaces, U+3000...)
//  to a font's Unicode cmap by mapping them to the existing space glyph.
//  Used by the custom-import path so imported fonts don't show tofu boxes.
//

import Foundation

enum FontCmapPatcher {
    static let spaceCodepoints: [UInt32] = [
        0x00A0, 0x2000, 0x2001, 0x2002, 0x2003, 0x2004, 0x2005, 0x2006,
        0x2007, 0x2008, 0x2009, 0x200A, 0x202F, 0x205F, 0x3000,
    ]

    // MARK: - byte helpers

    @inline(__always) static func be16(_ b: [UInt8], _ o: Int) -> Int {
        (Int(b[o]) << 8) | Int(b[o + 1])
    }
    @inline(__always) static func be32(_ b: [UInt8], _ o: Int) -> Int {
        (Int(b[o]) << 24) | (Int(b[o + 1]) << 16) | (Int(b[o + 2]) << 8) | Int(b[o + 3])
    }
    @inline(__always) static func put16(_ a: inout [UInt8], _ v: Int) {
        a.append(UInt8((v >> 8) & 0xff)); a.append(UInt8(v & 0xff))
    }
    @inline(__always) static func put32(_ a: inout [UInt8], _ v: Int) {
        a.append(UInt8((v >> 24) & 0xff)); a.append(UInt8((v >> 16) & 0xff))
        a.append(UInt8((v >> 8) & 0xff)); a.append(UInt8(v & 0xff))
    }
    static func checksum(_ d: [UInt8]) -> UInt32 {
        var sum: UInt32 = 0
        var i = 0
        while i < d.count {
            var w: UInt32 = 0
            for j in 0..<4 { w = (w << 8) | UInt32(i + j < d.count ? d[i + j] : 0) }
            sum = sum &+ w
            i += 4
        }
        return sum
    }

    // MARK: - format 4

    private static func parseFormat4(_ s: [UInt8], _ off: Int) -> [UInt32: Int]? {
        guard off + 14 <= s.count else { return nil }
        let segX2 = be16(s, off + 6)
        let segCount = segX2 / 2
        let endBase = off + 14
        let startBase = endBase + segX2 + 2
        let deltaBase = startBase + segX2
        let roBase = deltaBase + segX2
        guard roBase + segX2 <= s.count else { return nil }
        var map: [UInt32: Int] = [:]
        for i in 0..<segCount {
            let end = be16(s, endBase + i * 2)
            let start = be16(s, startBase + i * 2)
            let delta = be16(s, deltaBase + i * 2)
            let ro = be16(s, roBase + i * 2)
            if start > end || start == 0xFFFF { continue }
            for cp in start...end {
                let gid: Int
                if ro == 0 {
                    gid = (cp + delta) & 0xFFFF
                } else {
                    let addr = roBase + i * 2 + ro + (cp - start) * 2
                    guard addr + 2 <= s.count else { continue }
                    let g = be16(s, addr)
                    gid = g == 0 ? 0 : ((g + delta) & 0xFFFF)
                }
                map[UInt32(cp)] = gid
            }
        }
        return map
    }

    private static func buildFormat4(_ map: [UInt32: Int]) -> [UInt8] {
        let keys = map.keys.filter { $0 <= 0xFFFE }.sorted()
        // build runs with continuous gid
        var segs: [(start: Int, end: Int, delta: Int)] = []
        var i = 0
        while i < keys.count {
            let s0 = Int(keys[i]); let g0 = map[keys[i]] ?? 0
            var e = s0
            var j = i
            while j + 1 < keys.count {
                let ncp = Int(keys[j + 1]); let ng = map[keys[j + 1]] ?? 0
                let pg = map[keys[j]] ?? 0
                if ncp == e + 1 && ng == pg + 1 { e = ncp; j += 1 } else { break }
            }
            _ = g0
            let delta = ((map[UInt32(s0)] ?? 0) - s0) & 0xFFFF
            segs.append((s0, e, delta))
            i = j + 1
        }
        segs.append((0xFFFF, 0xFFFF, 1))
        let n = segs.count
        var out: [UInt8] = []
        let length = 16 + 8 * n
        put16(&out, 4); put16(&out, length); put16(&out, 0)
        let segX2 = n * 2
        var power = 1, es = 0
        while power * 2 <= n { power *= 2; es += 1 }
        let searchRange = power * 2
        put16(&out, segX2); put16(&out, searchRange); put16(&out, es); put16(&out, segX2 - searchRange)
        for s in segs { put16(&out, s.end) }
        put16(&out, 0) // reservedPad
        for s in segs { put16(&out, s.start) }
        for s in segs { put16(&out, s.delta) }
        for _ in segs { put16(&out, 0) }
        return out
    }

    // MARK: - format 12

    private static func parseFormat12(_ s: [UInt8], _ off: Int) -> [(UInt32, UInt32, Int)]? {
        guard off + 16 <= s.count else { return nil }
        let n = be32(s, off + 12)
        var groups: [(UInt32, UInt32, Int)] = []
        groups.reserveCapacity(n)
        for i in 0..<n {
            let p = off + 16 + i * 12
            guard p + 12 <= s.count else { break }
            let st = UInt32(be32(s, p)); let en = UInt32(be32(s, p + 4)); let sg = be32(s, p + 8)
            groups.append((st, en, sg))
        }
        return groups
    }
    private static func format12Contains(_ groups: [(UInt32, UInt32, Int)], _ cp: UInt32) -> Bool {
        for g in groups where cp >= g.0 && cp <= g.1 { return true }
        return false
    }
    private static func format12Glyph(_ groups: [(UInt32, UInt32, Int)], _ cp: UInt32) -> Int? {
        for g in groups where cp >= g.0 && cp <= g.1 { return g.2 + Int(cp - g.0) }
        return nil
    }
    private static func buildFormat12(_ groups: [(UInt32, UInt32, Int)]) -> [UInt8] {
        var out: [UInt8] = []
        put16(&out, 12); put16(&out, 0)
        put32(&out, 16 + groups.count * 12)
        put32(&out, 0)
        put32(&out, groups.count)
        for g in groups { put32(&out, Int(g.0)); put32(&out, Int(g.1)); put32(&out, g.2) }
        return out
    }

    // MARK: - cmap patch

    /// Patch a 'cmap' table: every whitespace cp maps to the space glyph.
    static func patchCmap(_ table: [UInt8]) -> [UInt8]? {
        guard table.count >= 4 else { return nil }
        let n = be16(table, 2)
        var fmt4Off: Int? = nil
        var fmt12Off: Int? = nil
        for i in 0..<n {
            let p = 4 + i * 8
            guard p + 8 <= table.count else { break }
            let off = be32(table, p + 4)
            guard off + 2 <= table.count else { continue }
            let fmt = be16(table, off)
            if fmt == 4 && fmt4Off == nil { fmt4Off = off }
            if fmt == 12 && fmt12Off == nil { fmt12Off = off }
        }
        guard fmt4Off != nil || fmt12Off != nil else { return nil }

        var map4: [UInt32: Int]? = fmt4Off.flatMap { parseFormat4(table, $0) }
        var g12: [(UInt32, UInt32, Int)]? = fmt12Off.flatMap { parseFormat12(table, $0) }

        // find space glyph
        var spaceGid: Int? = nil
        if let g = g12 { spaceGid = format12Glyph(g, 0x20) }
        if spaceGid == nil, let m = map4 { spaceGid = m[0x20] }
        guard let sp = spaceGid, sp != 0 else { return nil }

        // dot/circle placeholders for symbols present in system fonts (password dots etc.)
        let dotCodepoints: [UInt32] = [0x2027, 0x2219, 0x22C5, 0x2024, 0x25AA, 0x25E6,
                                       0x2B24, 0x2981, 0x29BF, 0xFF65, 0xFE45, 0xFE46,
                                       0x30FB, 0x00B7, 0x2022, 0x25CB, 0x25CF]
        var dotGid: Int? = nil
        for cand in [UInt32(0x25CF), 0x2022, 0x00B7, 0x2219, 0x2027] {
            if let g = g12 { if let gg = format12Glyph(g, cand) { dotGid = gg; break } }
            if dotGid == nil, let m = map4 { if let gg = m[cand] { dotGid = gg; break } }
        }
        if var m = map4 {
            for cp in spaceCodepoints where cp <= 0xFFFF {
                if m[cp] == nil { m[cp] = sp }
            }
            if let dg = dotGid {
                for cp in dotCodepoints where cp <= 0xFFFF && m[cp] == nil { m[cp] = dg }
            }
            map4 = m
        }
        if var g = g12 {
            for cp in spaceCodepoints where !format12Contains(g, cp) {
                g.append((cp, cp, sp))
            }
            if let dg = dotGid {
                for cp in dotCodepoints where !format12Contains(g, cp) {
                    g.append((cp, cp, dg))
                }
            }
            g.sort { $0.0 < $1.0 }
            var merged: [(UInt32, UInt32, Int)] = []
            for x in g {
                if let last = merged.last,
                   last.1 &+ 1 == x.0,
                   last.2 + Int(x.0 - last.0) == x.2 {
                    merged[merged.count - 1].1 = x.1
                } else {
                    merged.append(x)
                }
            }
            g12 = merged
        }

        // Build new cmap with fresh encoding records
        var sub4: [UInt8]? = map4.flatMap { buildFormat4($0) }
        var sub12: [UInt8]? = g12.flatMap { buildFormat12($0) }
        if sub4 == nil && sub12 == nil { return nil }

        var recs: [(Int, Int, Int)] = [] // pid, eid, offset
        var body: [UInt8] = []
        let nRecs: Int
        if sub4 != nil && sub12 != nil { nRecs = 2 } else { nRecs = 1 }
        let headerLen = 4 + nRecs * 8
        var off = headerLen
        if let s4 = sub4 {
            recs.append((3, 1, off))
            body += s4
            off += s4.count
            if off % 4 != 0 { let pad = 4 - off % 4; body += [UInt8](repeating: 0, count: pad); off += pad }
        }
        if let s12 = sub12 {
            recs.append((3, 10, off))
            body += s12
            off += s12.count
        }
        var out: [UInt8] = []
        put16(&out, 0); put16(&out, recs.count)
        for r in recs { put16(&out, r.0); put16(&out, r.1); put32(&out, r.2) }
        out += body
        return out
    }

    // MARK: - system font name (SFUI impersonation)

    /// Minimal name table matching patched larafonts ("System Font" / ".SFUI-Regular").
    static func systemNameTable() -> [UInt8] {
        let recs: [(Int, String)] = [
            (1, "System Font"), (2, "Regular"), (3, ".SF UI; 18.0d9e1; 2022-05-11"),
            (4, "System Font"), (6, ".SFUI-Regular"),
        ]
        var strings: [UInt8] = []
        var entries: [(Int, Int, Int)] = [] // nid, len, off
        for (nid, str) in recs {
            let d = Array(str.data(using: .utf16BigEndian) ?? Data())
            entries.append((nid, d.count, strings.count))
            strings += d
        }
        var out: [UInt8] = []
        put16(&out, 0); put16(&out, entries.count); put16(&out, 6 + 12 * entries.count)
        for e in entries {
            put16(&out, 3); put16(&out, 1); put16(&out, 0x409); put16(&out, e.0); put16(&out, e.1); put16(&out, e.2)
        }
        out += strings
        return out
    }

    // MARK: - SFUI template merge (same approach as larafonts fontpatch.py)

    private static func parseTables(_ bytes: [UInt8]) -> [String: [UInt8]]? {
        guard bytes.count >= 12 else { return nil }
        let numTables = be16(bytes, 4)
        guard numTables > 0, 12 + numTables * 16 <= bytes.count else { return nil }
        var out: [String: [UInt8]] = [:]
        for i in 0..<numTables {
            let p = 12 + i * 16
            let tag = String(bytes: bytes[p..<p + 4], encoding: .ascii) ?? ""
            let off = be32(bytes, p + 8); let len = be32(bytes, p + 12)
            guard off >= 0, len >= 0, off + len <= bytes.count else { return nil }
            out[tag] = Array(bytes[off..<off + len])
        }
        return out
    }

    /// Zero-variation gvar matching the template's axis count (glyphs keep their 400-weight outlines).
    private static func zeroGvar(axisCount: Int, glyphCount: Int) -> [UInt8] {
        let total = 20 + (glyphCount + 1) * 2
        var out: [UInt8] = []
        put32(&out, 0x00010000)
        put16(&out, axisCount)
        put16(&out, 0)                  // sharedTupleCount
        put32(&out, total)              // sharedTuplesOffset
        put16(&out, glyphCount)
        put16(&out, 0)                  // flags
        put32(&out, total)              // glyphVariationDataArrayOffset
        for _ in 0..<(glyphCount + 1) { put16(&out, 0) }
        return out
    }

    // MARK: - whole font patch

    /// Returns font data with a patched cmap and SFUI-compatible tables.
    /// When `template` (original SFUI.ttf) is given, the font keeps SFUI's fvar/STAT/avar/trak/MERG/meta
    /// tables and a zero gvar so iOS treats it as a proper system font (spacing/positioning rely on them).
    /// Works on single-face TTF/OTF; returns nil otherwise.
    static func patchFont(_ data: Data, template: Data? = nil) -> Data? {
        var src = [UInt8](data)
        guard src.count >= 12 else { return nil }
        if src[0] == 0x74 && src[1] == 0x74 && src[2] == 0x63 && src[3] == 0x66 { return nil } // ttcf: skip
        let sfnt = Array(src[0..<4])
        let numTables = be16(src, 4)
        guard numTables > 0, 12 + numTables * 16 <= src.count else { return nil }
        var tabs: [(tag: [UInt8], data: [UInt8])] = []
        tabs.reserveCapacity(numTables)
        var srcMap: [String: [UInt8]] = [:]
        for i in 0..<numTables {
            let p = 12 + i * 16
            let tag = Array(src[p..<p + 4])
            let off = be32(src, p + 8); let len = be32(src, p + 12)
            guard off >= 0, len >= 0, off + len <= src.count else { return nil }
            var td = Array(src[off..<off + len])
            let tagStr = String(bytes: tag, encoding: .ascii) ?? ""
            if tagStr == "cmap" {
                guard let patched = patchCmap(td) else { return nil }
                td = patched
            } else if tagStr == "name" {
                // Rename to .SFUI-Regular / System Font so iOS treats it as the system font
                td = systemNameTable()
            }
            tabs.append((tag, td))
            srcMap[tagStr] = td
        }
        if let template = template, srcMap["glyf"] != nil,
           let maxp = srcMap["maxp"], maxp.count >= 6,
           let tplMap = parseTables([UInt8](template)),
           let fvar = tplMap["fvar"], fvar.count >= 12 {
            let glyphCount = be16(maxp, 4)
            let axisCount = be16(fvar, 8)
            for k in ["HVAR", "MVAR", "VVAR", "fvar", "STAT", "avar", "trak", "MERG", "meta", "gvar", "vhea", "vmtx", "VORG"] {
                srcMap.removeValue(forKey: k)
            }
            for k in ["fvar", "STAT", "avar", "trak", "MERG", "meta", "name"] {
                if let d = tplMap[k] { srcMap[k] = d }
            }
            srcMap["gvar"] = zeroGvar(axisCount: axisCount, glyphCount: glyphCount)
            tabs = srcMap.map { (tag: Array($0.key.utf8), data: $0.value) }
        }
        tabs.sort { $0.tag.lexicographicallyPrecedes($1.tag) }
        // layout
        let n = tabs.count
        let recSize = 12 + 16 * n
        var cur = recSize
        var offs: [Int] = []
        for t in tabs {
            offs.append(cur)
            cur += t.data.count
            if cur % 4 != 0 { cur += 4 - cur % 4 }
        }
        var out: [UInt8] = []
        out.reserveCapacity(cur)
        out += sfnt
        var power = 1, es = 0
        while power * 2 <= n { power *= 2; es += 1 }
        put16(&out, n); put16(&out, power * 16); put16(&out, es); put16(&out, n * 16 - power * 16)
        for (i, t) in tabs.enumerated() {
            out += t.tag; put32(&out, Int(checksum(t.data))); put32(&out, offs[i]); put32(&out, t.data.count)
        }
        for t in tabs {
            out += t.data
            while out.count % 4 != 0 { out.append(0) }
        }
        _ = src
        return Data(out)
    }
}
