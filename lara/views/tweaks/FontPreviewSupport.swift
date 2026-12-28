//
//  FontPreviewSupport.swift
//  FontSwap
//  Renders preview text in bundled font files (CJK TTC / Latin TTF).
//

import SwiftUI
import CoreText
import UIKit

final class FontPreviewCache {
    static let shared = FontPreviewCache()
    private var cache: [String: Font] = [:]
    private var failed = Set<String>()

    func font(resource: String, ext: String, nameContains: String?, size: CGFloat) -> Font? {
        let key = "\(resource)|\(nameContains ?? "")|\(size)"
        if let f = cache[key] { return f }
        if failed.contains(key) { return nil }
        guard let url = Bundle.main.url(forResource: resource, withExtension: ext),
              let descs = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor],
              !descs.isEmpty else {
            failed.insert(key)
            return nil
        }
        var d = descs[0]
        if let n = nameContains,
           let m = descs.first(where: { ((CTFontDescriptorCopyAttribute($0, kCTFontNameAttribute) as? String) ?? "").contains(n) }) {
            d = m
        }
        let ct = CTFontCreateWithFontDescriptor(d, size, nil)
        let ui = ct as UIFont
        let f = Font(ui)
        cache[key] = f
        return f
    }
}
