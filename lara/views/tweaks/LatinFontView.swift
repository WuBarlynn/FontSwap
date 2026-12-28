//
//  LatinFontView.swift
//  FontSwap
//  One-tap Latin/system font (SFUI.ttf) replacement from the bundled library.
//

import SwiftUI

struct LatinFontView: View {
    @ObservedObject var mgr: laramgr
    @State private var status: String = ""
    @State private var working = false

    private let fonts: [(title: String, resource: String)] = [
        ("Chococooky", "Chococooky"),
        ("Comic Sans MS", "Comic_Sans_MS"),
        ("DejaVu Sans Condensed", "DejaVu_Sans_Condensed"),
        ("DejaVu Sans Mono", "DejaVu_Sans_Mono"),
        ("DejaVu Serif", "DejaVu_Serif"),
        ("Fira Sans Regular", "Fira_Sans_Regular"),
        ("Go Mono", "Go_Mono"),
        ("Go Regular", "Go_Regular"),
        ("QuickSand", "QuickSand"),
        ("Segoe UI", "Segoe_UI"),
    ]

    var body: some View {
        List {
            Section {
                Text("替换英文/数字系统字体（SFUI.ttf），来自 lara-fonts 字库。应用后自动清理字体缓存并注销。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if !mgr.dsready {
                    Text("请先 Run Exploit 并初始化系统").font(.footnote).foregroundStyle(.orange)
                }
                ForEach(fonts, id: \.resource) { f in
                    Button(f.title) { apply(f) }
                        .disabled(working || !mgr.dsready)
                }
            } header: {
                Text("英文字体 (SFUI)")
            }

            Section {
                Button("还原默认英文字体") { restore() }
                Button("清除字体缓存 (fontd)") {
                    lara_flush_font_caches()
                    status = "字体缓存已清理"
                    mgr.logmsg("[LatinFont] cache flush (manual)")
                }
                Button("Respring") { mgr.respring() }
            }

            Section(header: Text("状态")) {
                Text(status.isEmpty ? "就绪" : status).font(.footnote)
            }
        }
        .navigationTitle("英文字体")
    }

    private func apply(_ f: (title: String, resource: String)) {
        guard !working else { return }
        working = true
        status = "正在应用 \(f.title)…"
        mgr.logmsg("[LatinFont] apply \(f.title)")
        guard let url = Bundle.main.url(forResource: f.resource, withExtension: "ttf") else {
            status = "内置字体缺失：\(f.resource)"
            working = false
            return
        }
        DispatchQueue.global(qos: .userInitiated).async {
            let res = FontOverwriteSafety.backupAndOverwrite(mgr: mgr, target: laramgr.fontpath, sourceURL: url)
            DispatchQueue.main.async {
                self.working = false
                if res.ok {
                    lara_flush_font_caches()
                    self.status = "已应用 \(f.title)，正在注销…"
                    mgr.logmsg("[LatinFont] applied \(f.title): \(res.message)")
                    mgr.respring()
                } else {
                    self.status = res.message
                    mgr.logmsg("[LatinFont] failed \(f.title): \(res.message)")
                }
            }
        }
    }

    private func restore() {
        status = "正在还原…"
        DispatchQueue.global(qos: .userInitiated).async {
            let res = FontOverwriteSafety.restore(mgr: mgr, target: laramgr.fontpath)
            DispatchQueue.main.async {
                if res.ok {
                    lara_flush_font_caches()
                    status = "已还原，正在注销…"
                    mgr.respring()
                } else {
                    status = res.message
                }
            }
        }
    }
}
