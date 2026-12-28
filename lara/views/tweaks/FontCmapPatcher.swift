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

    private static func stripCJKCodepoint(_ cp: UInt32) -> Bool {
        (cp >= 0x2E80 && cp <= 0x2FFF) || (cp >= 0x3000 && cp <= 0x303F) ||
        (cp >= 0x3040 && cp <= 0x30FF) || (cp >= 0x3100 && cp <= 0x33FF) ||
        (cp >= 0xFE30 && cp <= 0xFE4F) || (cp >= 0xFE50 && cp <= 0xFE6F) ||
        (cp >= 0xFF00 && cp <= 0xFFEF) || cp == 0x00AD || cp == 0x2015
    }

    private static func filterRanges(_ g: [(UInt32, UInt32, Int)]) -> [(UInt32, UInt32, Int)] {
        var out: [(UInt32, UInt32, Int)] = []
        for (st, en, sg) in g {
            var cur = st
            while cur <= en {
                if stripCJKCodepoint(cur) { cur += 1; continue }
                var e = cur
                while e < en && !stripCJKCodepoint(e + 1) { e += 1 }
                out.append((cur, e, sg + Int(cur - st)))
                cur = e + 1
            }
        }
        return out
    }

    /// Patch a 'cmap' table: whitespace/dot codepoints, optional CJK stripping for Latin imports.
    static func patchCmap(_ table: [UInt8], latinMode: Bool = false, zeroGid: Int? = nil) -> [UInt8]? {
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
        if latinMode {
            map4 = map4.map { $0.filter { !stripCJKCodepoint($0.key) } }
            g12 = g12.map { filterRanges($0) }
        }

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
        var extraDots = dotCodepoints
        if latinMode { extraDots += [0x30FB, 0xFF65, 0xFE45, 0xFE46] }
        extraDots.append(0xF79A) // SFUI password-dot PUA glyph
        let zeroCps: [UInt32] = [0xFFFC, 0x2060, 0x2028, 0x2029, 0xFEFF]
        if var m = map4 {
            for cp in spaceCodepoints where cp <= 0xFFFF {
                if m[cp] == nil { m[cp] = sp }
            }
            if let dg = dotGid {
                for cp in extraDots where cp <= 0xFFFF && m[cp] == nil { m[cp] = dg }
            }
            if let zg = zeroGid {
                for cp in zeroCps where m[cp] == nil { m[cp] = zg }
            }
            map4 = m
        }
        if var g = g12 {
            for cp in spaceCodepoints where !format12Contains(g, cp) {
                g.append((cp, cp, sp))
            }
            if let dg = dotGid {
                for cp in extraDots where !format12Contains(g, cp) {
                    g.append((cp, cp, dg))
                }
            }
            if let zg = zeroGid {
                for cp in zeroCps where !format12Contains(g, cp) {
                    g.append((cp, cp, zg))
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

    // MARK: - upem normalization (TrueType glyf)

    private static func i16(_ b: [UInt8], _ o: Int) -> Int {
        guard o + 2 <= b.count else { return 0 }
        let v = be16(b, o)
        return v >= 0x8000 ? v - 0x10000 : v
    }
    private static func setI16(_ a: inout [UInt8], _ o: Int, _ v: Int) {
        guard o + 2 <= a.count else { return }
        let u = v & 0xFFFF
        a[o] = UInt8((u >> 8) & 0xFF); a[o + 1] = UInt8(u & 0xFF)
    }
    private static func putI16(_ a: inout [UInt8], _ v: Int) { put16(&a, v & 0xFFFF) }
    private static func scl(_ v: Double) -> Int { Int(v.rounded()) }

    private static func scaleGlyph(_ g: [UInt8], _ factor: Double) -> [UInt8] {
        guard g.count >= 10 else { return g }
        let nc = i16(g, 0)
        if nc == 0 {
            var out = g
            for k in 0..<4 { setI16(&out, 2 + k * 2, scl(Double(i16(g, 2 + k * 2)) * factor)) }
            return out
        }
        if nc > 0 {
            var pos = 10
            guard pos + nc * 2 + 2 <= g.count else { return g }
            var endPts: [Int] = []
            for _ in 0..<nc { endPts.append(be16(g, pos)); pos += 2 }
            let nPts = (endPts.last ?? -1) + 1
            let instrLen = be16(g, pos); pos += 2 + instrLen
            guard nPts > 0, pos <= g.count else { return g }
            var flags: [UInt8] = []
            flags.reserveCapacity(nPts)
            while flags.count < nPts {
                guard pos < g.count else { break }
                let f = g[pos]; pos += 1
                flags.append(f)
                if f & 0x08 != 0 {
                    guard pos < g.count else { break }
                    let r = Int(g[pos]); pos += 1
                    for _ in 0..<r where flags.count < nPts { flags.append(f) }
                }
            }
            let n = flags.count
            var xs: [Int] = []; xs.reserveCapacity(n)
            var x = 0
            for f in flags {
                let dx: Int
                if f & 0x02 != 0 {
                    let b = pos < g.count ? Int(g[pos]) : 0; pos += 1
                    dx = (f & 0x10 != 0) ? b : -b
                } else if f & 0x10 != 0 { dx = 0 }
                else { dx = i16(g, pos); pos += 2 }
                x += dx; xs.append(x)
            }
            var ys: [Int] = []; ys.reserveCapacity(n)
            var y = 0
            for f in flags {
                let dy: Int
                if f & 0x04 != 0 {
                    let b = pos < g.count ? Int(g[pos]) : 0; pos += 1
                    dy = (f & 0x20 != 0) ? b : -b
                } else if f & 0x20 != 0 { dy = 0 }
                else { dy = i16(g, pos); pos += 2 }
                y += dy; ys.append(y)
            }
            let sxs = xs.map { scl(Double($0) * factor) }
            let sys = ys.map { scl(Double($0) * factor) }
            let xmin = sxs.min() ?? 0, xmax = sxs.max() ?? 0
            let ymin = sys.min() ?? 0, ymax = sys.max() ?? 0
            var out: [UInt8] = []
            putI16(&out, nc); putI16(&out, xmin); putI16(&out, ymin); putI16(&out, xmax); putI16(&out, ymax)
            for e in endPts { put16(&out, e) }
            put16(&out, 0) // drop old instructions (hinting is invalid after scaling)
            var newFlags: [UInt8] = []
            var xBytes: [UInt8] = []
            var yBytes: [UInt8] = []
            var px = 0, py = 0
            for i in 0..<n {
                var f: UInt8 = flags[i] & 0x01
                let dx = sxs[i] - px; px = sxs[i]
                let dy = sys[i] - py; py = sys[i]
                if dx == 0 { f |= 0x10 }
                else if dx >= -255 && dx <= 255 {
                    f |= 0x02
                    if dx > 0 { f |= 0x10; xBytes.append(UInt8(dx)) } else { xBytes.append(UInt8(-dx)) }
                } else {
                    xBytes.append(UInt8((dx >> 8) & 0xFF)); xBytes.append(UInt8(dx & 0xFF))
                }
                if dy == 0 { f |= 0x20 }
                else if dy >= -255 && dy <= 255 {
                    f |= 0x04
                    if dy > 0 { f |= 0x20; yBytes.append(UInt8(dy)) } else { yBytes.append(UInt8(-dy)) }
                } else {
                    yBytes.append(UInt8((dy >> 8) & 0xFF)); yBytes.append(UInt8(dy & 0xFF))
                }
                newFlags.append(f)
            }
            out += newFlags; out += xBytes; out += yBytes
            return out
        }
        // composite glyph
        var out = g
        for k in 0..<4 { setI16(&out, 2 + k * 2, scl(Double(i16(g, 2 + k * 2)) * factor)) }
        var pos = 10
        while pos + 4 <= g.count {
            let flags = be16(g, pos)
            let hasWords = (flags & 0x0001) != 0
            let hasXY = (flags & 0x0002) != 0
            pos += 4
            if hasWords {
                if pos + 4 <= g.count {
                    if hasXY {
                        setI16(&out, pos, scl(Double(i16(g, pos)) * factor))
                        setI16(&out, pos + 2, scl(Double(i16(g, pos + 2)) * factor))
                    }
                    pos += 4
                } else { break }
            } else {
                if hasXY && pos + 2 <= g.count {
                    let v1 = scl(Double(Int8(bitPattern: g[pos])) * factor)
                    let v2 = scl(Double(Int8(bitPattern: g[pos + 1])) * factor)
                    out[pos] = UInt8(bitPattern: Int8(clamping: v1))
                    out[pos + 1] = UInt8(bitPattern: Int8(clamping: v2))
                }
                pos += 2
            }
            if (flags & 0x0008) != 0 { pos += 2 }
            else if (flags & 0x0040) != 0 { pos += 4 }
            else if (flags & 0x0080) != 0 { pos += 8 }
            if (flags & 0x0020) == 0 { break }
        }
        return out
    }

    /// Rescale all TrueType metrics/outlines to 2048 unitsPerEm (SFUI's design units).
    private static func normalizeUpem(_ m: inout [String: [UInt8]], factor: Double) {
        guard var head = m["head"], head.count >= 54,
              var hhea = m["hhea"], hhea.count >= 36,
              var os2 = m["OS/2"], os2.count >= 78,
              var hmtx = m["hmtx"],
              let maxp = m["maxp"], maxp.count >= 6,
              let glyf = m["glyf"], let loca = m["loca"] else { return }
        let numGlyphs = be16(maxp, 4)
        let numHM = be16(hhea, 34)
        let indexToLoc = be16(head, 50)
        var oldOffsets: [Int] = []
        oldOffsets.reserveCapacity(numGlyphs + 1)
        if indexToLoc == 0 {
            guard loca.count >= (numGlyphs + 1) * 2 else { return }
            for i in 0...numGlyphs { oldOffsets.append(Int(be16(loca, i * 2)) * 2) }
        } else {
            guard loca.count >= (numGlyphs + 1) * 4 else { return }
            for i in 0...numGlyphs { oldOffsets.append(be32(loca, i * 4)) }
        }
        guard numHM > 0, hmtx.count >= numHM * 4 else { return }

        // scale glyf + rebuild loca (long format)
        var newGlyf: [UInt8] = []
        var newLoca: [UInt8] = []
        for i in 0..<numGlyphs {
            put32(&newLoca, newGlyf.count)
            let a = oldOffsets[i], b = oldOffsets[i + 1]
            if b > a, a >= 0, b <= glyf.count {
                let g = scaleGlyph(Array(glyf[a..<b]), factor)
                newGlyf += g
                while newGlyf.count % 4 != 0 { newGlyf.append(0) }
            }
        }
        put32(&newLoca, newGlyf.count)

        // scale hmtx
        var newHmtx = hmtx
        for i in 0..<numGlyphs {
            if i < numHM {
                let adv = scl(Double(be16(hmtx, i * 4)) * factor)
                let lsb = scl(Double(i16(hmtx, i * 4 + 2)) * factor)
                setI16(&newHmtx, i * 4, adv); setI16(&newHmtx, i * 4 + 2, lsb)
            } else {
                let o = numHM * 4 + (i - numHM) * 2
                setI16(&newHmtx, o, scl(Double(i16(hmtx, o)) * factor))
            }
        }

        // head
        setI16(&head, 18, 2048)
        for k in 0..<4 { setI16(&head, 36 + k * 2, scl(Double(i16(head, 36 + k * 2)) * factor)) }
        setI16(&head, 50, 1) // long loca
        // hhea
        for off in [4, 6, 8, 10, 12, 14, 16, 22] {
            setI16(&hhea, off, scl(Double(i16(hhea, off)) * factor))
        }
        // OS/2 vertical metrics + xAvg
        for off in [10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 68, 70, 72, 74, 76] {
            let raw = (off == 74 || off == 76) ? be16(os2, off) : i16(os2, off)
            setI16(&os2, off, scl(Double(raw) * factor))
        }
        let os2Ver = be16(os2, 0)
        if os2Ver >= 2 && os2.count >= 90 {
            for off in [86, 88] { setI16(&os2, off, scl(Double(i16(os2, off)) * factor)) }
        }
        var advSum = 0, advCount = 0
        for i in 0..<numGlyphs {
            let adv: Int
            if i < numHM { adv = be16(newHmtx, i * 4) }
            else { adv = be16(newHmtx, (numHM - 1) * 4) }
            if adv > 0 { advSum += adv; advCount += 1 }
        }
        if advCount > 0 { setI16(&os2, 2, min(32767, advSum / advCount)) }
        if os2.count >= 64 { setI16(&os2, 62, 0b1000000) } // fsSelection: Regular
        // post underline
        if var post = m["post"], post.count >= 12 {
            setI16(&post, 8, scl(Double(i16(post, 8)) * factor))
            setI16(&post, 10, scl(Double(i16(post, 10)) * factor))
            m["post"] = post
        }
        m["head"] = head; m["hhea"] = hhea; m["OS/2"] = os2
        m["hmtx"] = newHmtx; m["glyf"] = newGlyf; m["loca"] = newLoca
        // stale hinting / pixel-size metrics / unscaled GPOS
        for t in ["GPOS", "fpgm", "prep", "cvt ", "VDMX", "LTSH", "hdmx"] { m.removeValue(forKey: t) }
    }

    private static func glyphMapFromCmap(_ table: [UInt8]) -> [UInt32: Int] {
        var out: [UInt32: Int] = [:]
        guard table.count >= 4 else { return out }
        let n = be16(table, 2)
        for i in 0..<n {
            let p = 4 + i * 8
            guard p + 8 <= table.count else { break }
            let off = be32(table, p + 4)
            guard off + 2 <= table.count else { continue }
            let fmt = be16(table, off)
            if fmt == 4, let m = parseFormat4(table, off) {
                for (k, v) in m where out[k] == nil { out[k] = v }
            } else if fmt == 12, let g = parseFormat12(table, off) {
                for (st, en, sg) in g {
                    if st > 0x10FFFF { continue }
                    let hi = min(en, 0x10FFFF)
                    var cp = st
                    while cp <= hi { if out[cp] == nil { out[cp] = sg + Int(cp - st) }; cp += 1 }
                }
            }
        }
        return out
    }

    private static func hmtxAdvance(_ srcMap: [String: [UInt8]], _ gid: Int) -> Int? {
        guard let hmtx = srcMap["hmtx"], let hhea = srcMap["hhea"], hhea.count >= 36,
              let maxp = srcMap["maxp"], maxp.count >= 6 else { return nil }
        let nHM = be16(hhea, 34)
        let numGlyphs = be16(maxp, 4)
        guard gid >= 0, gid < numGlyphs, nHM > 0 else { return nil }
        if gid < nHM {
            guard gid * 4 + 2 <= hmtx.count else { return nil }
            return be16(hmtx, gid * 4)
        }
        guard (nHM - 1) * 4 + 2 <= hmtx.count else { return nil }
        return be16(hmtx, (nHM - 1) * 4)
    }

    private static func findZeroWidthGlyph(_ srcMap: [String: [UInt8]], cmapMap: [UInt32: Int]) -> Int? {
        for cp: UInt32 in [0x200B, 0x200C, 0x200D, 0xFEFF, 0x2060, 0x2061, 0x2062, 0x2063, 0x180E] {
            if let g = cmapMap[cp], g != 0, let adv = hmtxAdvance(srcMap, g), adv == 0 { return g }
        }
        guard let hmtx = srcMap["hmtx"], let hhea = srcMap["hhea"], hhea.count >= 36,
              let maxp = srcMap["maxp"], maxp.count >= 6 else { return nil }
        let nHM = be16(hhea, 34), numGlyphs = be16(maxp, 4)
        guard nHM > 0, hmtx.count >= nHM * 4 else { return nil }
        if let head = srcMap["head"], head.count >= 54, let glyf = srcMap["glyf"], let loca = srcMap["loca"] {
            let idxFmt = be16(head, 50)
            func locaOff(_ i: Int) -> Int? {
                if idxFmt == 0 {
                    guard i * 2 + 2 <= loca.count else { return nil }
                    return be16(loca, i * 2) * 2
                }
                guard i * 4 + 4 <= loca.count else { return nil }
                return be32(loca, i * 4)
            }
            for gid in 1..<numGlyphs {
                if let adv = hmtxAdvance(srcMap, gid), adv == 0,
                   let a = locaOff(gid), let b = locaOff(gid + 1), b > a, a + 2 <= glyf.count,
                   i16(glyf, a) == 0 { return gid }
            }
        }
        for gid in 1..<numGlyphs {
            if let adv = hmtxAdvance(srcMap, gid), adv == 0 { return gid }
        }
        return nil
    }

    /// iOS 27 PingFang centers fullwidth punctuation inside the em box (GSUB locl); replicate it
    /// for imported Chinese fonts by adjusting the glyphs' left side bearing in hmtx.
    private static func centerFullwidthPunctuation(_ srcMap: inout [String: [UInt8]]) {
        guard var hmtx = srcMap["hmtx"], let head = srcMap["head"], head.count >= 54,
              let hhea = srcMap["hhea"], hhea.count >= 36, let maxp = srcMap["maxp"], maxp.count >= 6,
              let glyf = srcMap["glyf"], let loca = srcMap["loca"], let cmap = srcMap["cmap"] else { return }
        let cmapMap = glyphMapFromCmap(cmap)
        let nHM = be16(hhea, 34), numGlyphs = be16(maxp, 4)
        guard nHM > 0, nHM <= numGlyphs else { return }
        let idxFmt = be16(head, 50)
        func locaOff(_ i: Int) -> Int? {
            if idxFmt == 0 {
                guard i * 2 + 2 <= loca.count else { return nil }
                return be16(loca, i * 2) * 2
            }
            guard i * 4 + 4 <= loca.count else { return nil }
            return be32(loca, i * 4)
        }
        let cps: [UInt32] = [0x3001, 0x3002, 0xFF01, 0xFF0C, 0xFF0E, 0xFF1A, 0xFF1B, 0xFF1F]
        var changed = false
        for cp in cps {
            guard let gid = cmapMap[cp], gid > 0,
                  let a = locaOff(gid), let b = locaOff(gid + 1), b >= a + 10, a + 10 <= glyf.count else { continue }
            if i16(glyf, a) <= 0 { continue }
            let xmin = i16(glyf, a + 2), xmax = i16(glyf, a + 6)
            let width = xmax - xmin
            let adv = hmtxAdvance(srcMap, gid) ?? 0
            guard adv > width else { continue }
            let desired = (adv - width) / 2
            if gid < nHM, gid * 4 + 2 <= hmtx.count {
                setI16(&hmtx, gid * 4 + 2, desired); changed = true
            } else if gid >= nHM {
                let o = nHM * 4 + (gid - nHM) * 2
                if o + 2 <= hmtx.count { setI16(&hmtx, o, desired); changed = true }
            }
        }
        if changed { srcMap["hmtx"] = hmtx }
    }

    // MARK: - whole font patch

    /// Returns font data with a patched cmap and SFUI-compatible tables.
    /// When `template` (original SFUI.ttf) is given, the font keeps SFUI's fvar/STAT/avar/trak/MERG/meta
    /// tables and a zero gvar so iOS treats it as a proper system font (spacing/positioning rely on them).
    /// TrueType fonts with a different unitsPerEm are rescaled to SFUI's 2048.
    /// Works on single-face TTF/OTF; returns nil otherwise.
    static func patchFont(_ data: Data, template: Data? = nil) -> Data? {
        var src = [UInt8](data)
        guard src.count >= 12 else { return nil }
        if src[0] == 0x74 && src[1] == 0x74 && src[2] == 0x63 && src[3] == 0x66 { return nil } // ttcf: skip
        let sfnt = Array(src[0..<4])
        let numTables = be16(src, 4)
        guard numTables > 0, 12 + numTables * 16 <= src.count else { return nil }
        var srcMap: [String: [UInt8]] = [:]
        for i in 0..<numTables {
            let p = 12 + i * 16
            let tag = Array(src[p..<p + 4])
            let off = be32(src, p + 8); let len = be32(src, p + 12)
            guard off >= 0, len >= 0, off + len <= src.count else { return nil }
            let tagStr = String(bytes: tag, encoding: .ascii) ?? ""
            srcMap[tagStr] = Array(src[off..<off + len])
        }
        guard let rawCmap = srcMap["cmap"] else { return nil }
        let baseMap = glyphMapFromCmap(rawCmap)
        let zeroGid = findZeroWidthGlyph(srcMap, cmapMap: baseMap)
        guard let patchedCmap = patchCmap(rawCmap, latinMode: template != nil, zeroGid: zeroGid) else { return nil }
        srcMap["cmap"] = patchedCmap
        // Rename to .SFUI-Regular / System Font so iOS treats it as the system font
        srcMap["name"] = systemNameTable()
        if template == nil { centerFullwidthPunctuation(&srcMap) }
        var tabs: [(tag: [UInt8], data: [UInt8])] = srcMap.map { (tag: Array($0.key.utf8), data: $0.value) }
        if let template = template, srcMap["glyf"] != nil,
           let maxp = srcMap["maxp"], maxp.count >= 6,
           let tplMap = parseTables([UInt8](template)),
           let fvar = tplMap["fvar"], fvar.count >= 12 {
            let glyphCount = be16(maxp, 4)
            let axisCount = be16(fvar, 8)
            if let head = srcMap["head"], head.count >= 20 {
                let upem = be16(head, 18)
                if upem > 0 && upem != 2048 {
                    normalizeUpem(&srcMap, factor: 2048.0 / Double(upem))
                }
            }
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
