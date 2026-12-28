//
//  LatinFontView.swift
//  FontSwap
//  One-tap Latin/system font (SFUI.ttf) replacement from the bundled library.
//

import SwiftUI
import UniformTypeIdentifiers

struct LatinFontView: View {
    @ObservedObject var mgr: laramgr
    @State private var status: String = ""
    @State private var working = false
    @State private var showRespringPrompt = false
    @State private var showImporter = false

    private let fonts: [(title: String, resource: String)] = [
        ("975圆体 (英文)", "LXGW975Yuan-Latin"),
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
                Text("注意：字体替换只在本次开机内生效，重启 iPhone 后恢复系统默认字体，需要重新 Run Exploit → Initialize System 再应用。")
                    .font(.footnote)
                    .foregroundStyle(.red)
                if !mgr.dsready {
                    Text("请先 Run Exploit 并初始化系统").font(.footnote).foregroundStyle(.orange)
                }
                ForEach(fonts, id: \.resource) { f in
                    Button {
                        apply(f)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(f.title).fontWeight(.medium)
                            Text("The quick brown fox 0123456789")
                                .font(FontPreviewCache.shared.font(resource: f.resource, ext: "ttf", nameContains: nil, size: 20) ?? .body)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                    }
                    .disabled(working || !mgr.dsready)
                }
            } header: {
                Text("英文字体 (SFUI)")
            }

            Section {
                Button("选择字体文件并应用…") { showImporter = true }
                    .disabled(working || !mgr.dsready)
                Text("选任意英文 .ttf/.otf（文件需小于原 SFUI.ttf，约 7.5MB）")
                    .font(.caption).foregroundStyle(.secondary)
            } header: {
                Text("自定义英文字体")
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
        .alert("需要注销生效", isPresented: $showRespringPrompt) {
            Button("立即注销") { mgr.respring() }
            Button("稍后", role: .cancel) { }
        } message: {
            Text("字体已写入并清理字体缓存。注销（Respring）后生效，现在注销吗？")
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.item], allowsMultipleSelection: false) { result in
            if case .success(let urls) = result, let url = urls.first {
                applyCustom(url: url)
            }
        }
    }

    private func applyCustom(url: URL) {
        guard !working else { return }
        working = true
        status = "正在应用 \(url.lastPathComponent)…"
        mgr.logmsg("[LatinFont] custom import \(url.lastPathComponent)")
        DispatchQueue.global(qos: .userInitiated).async {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            // Patch cmap + transplant SFUI template tables (fvar/STAT/avar/trak/MERG/meta/gvar)
            // so iOS treats the imported font as a real system font with correct spacing/positioning.
            var sourceURL = url
            var tmpURL: URL? = nil
            if let data = try? Data(contentsOf: url) {
                // Always use the bundled, verified SFUI-compatible template (contains fvar/STAT/avar/trak/MERG/meta/name).
                var template = Bundle.main.url(forResource: "LXGW975Yuan-Latin", withExtension: "ttf").flatMap { try? Data(contentsOf: $0) }
                if template == nil || (template?.count ?? 0) < 12 {
                    let backup = FontOverwriteSafety.backupURL(for: laramgr.fontpath)
                    template = try? Data(contentsOf: backup)
                }
                let patched = FontCmapPatcher.patchFont(data, template: template) ?? data
                let tmp = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("custom-latin-\(UUID().uuidString).ttf")
                if (try? patched.write(to: tmp)) != nil {
                    tmpURL = tmp
                    sourceURL = tmp
                }
            }
            let res = FontOverwriteSafety.backupAndOverwrite(mgr: mgr, target: laramgr.fontpath, sourceURL: sourceURL)
            if let t = tmpURL { try? FileManager.default.removeItem(at: t) }
            DispatchQueue.main.async {
                self.working = false
                if res.ok {
                    lara_flush_font_caches()
                    self.status = "已应用 \(url.lastPathComponent)，等待注销生效"
                    mgr.logmsg("[LatinFont] custom applied: \(res.message)")
                    self.showRespringPrompt = true
                } else {
                    self.status = res.message
                    mgr.logmsg("[LatinFont] custom failed: \(res.message)")
                }
            }
        }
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
                    self.status = "已应用 \(f.title)，等待注销生效"
                    mgr.logmsg("[LatinFont] applied \(f.title): \(res.message)")
                    self.showRespringPrompt = true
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
                    status = "已还原，等待注销生效"
                    showRespringPrompt = true
                } else {
                    status = res.message
                }
            }
        }
    }
}
