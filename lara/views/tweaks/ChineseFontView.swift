//
//  ChineseFontView.swift
//  lara (patched)
//  One-tap Chinese system font (PingFangUI.ttc) replacement.
//

import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ChineseFontView: View {
    @ObservedObject var mgr: laramgr
    @State private var status: String = ""
    @State private var working = false
    @State private var showImporter = false
    @State private var showRespringPrompt = false

    private let target = "/System/Library/PrivateFrameworks/FontServices.framework/CorePrivate/PingFangUI.ttc"

    private let fonts: [(title: String, resource: String, desc: String)] = [
        ("975圆体", "PingFangUI-975All.ttc", "圆润 · 常规/中粗/粗三档字重"),
        ("资源圆体", "PingFangUI-RHR.ttc", "思源柔黑风格 · 圆润饱满"),
        ("KirakaraMaru", "PingFangUI-Kira.ttc", "日系圆体 · 很圆很可爱"),
        ("站酷快乐体", "PingFangUI-ZCOOLKuaiLe.ttc", "圆润可爱手写"),
        ("得意黑", "PingFangUI-SmileySans.ttc", "现代个性黑体（倾斜）"),
        ("霞鹜漫黑", "PingFangUI-LXGWMarker.ttc", "马克笔手写风"),
        ("最像素 Zpix", "PingFangUI-zpix.ttc", "像素风 · 汉字最全"),
        ("马善政楷书", "PingFangUI-MaShanZheng.ttc", "毛笔楷书"),
        ("站酷小薇", "PingFangUI-ZCOOLXiaoWei.ttc", "文艺宋体"),
    ]

    var body: some View {
        List {
            Section {
                Text("直接替换系统中文界面字体 PingFangUI.ttc（268 个 face 已对齐）。应用后自动清理字体缓存并注销。重启 iPhone 即恢复原字体。")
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
                            Text("永和九年，你好世界 Hello Aa 123")
                                .font(FontPreviewCache.shared.font(resource: (f.resource as NSString).deletingPathExtension, ext: (f.resource as NSString).pathExtension, nameContains: "TextSC-Regular", size: 20) ?? .body)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            Text(f.desc).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .disabled(working || !mgr.dsready)
                }
            } header: {
                Text("中文字体 (PingFang)")
            }

            Section {
                Button("选择字体文件并应用…") {
                    showImporter = true
                }
                .disabled(working || !mgr.dsready)
                Text("选任意 .ttf/.otf/.ttc，App 会自动把它的字体名改成 PingFangUI 的 268 个 face 再替换（自动清缓存并注销）。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } header: {
                Text("自定义中文字体")
            }

            Section {
                Button("清除字体缓存 (fontd)") {
                    lara_flush_font_caches()
                    status = "字体缓存已清理，respring 后生效"
                    mgr.logmsg("[ChineseFont] cache flush (manual)")
                }
                Button("还原原字体（备份）") {
                    restoreBackup()
                }
                Button("Respring") {
                    mgr.respring()
                }
            }

            Section(header: Text("状态")) {
                Text(status.isEmpty ? "就绪" : status).font(.footnote)
            }
        }
        .navigationTitle("中文字体")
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
        status = "正在处理 \(url.lastPathComponent)…"
        mgr.logmsg("[ChineseFont] custom import \(url.lastPathComponent)")
        let targetPath = target
        let bk = backupURL()
        DispatchQueue.global(qos: .userInitiated).async {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            var ok = false
            var msg = ""
            var builtSize = 0
            do {
                let srcData = try Data(contentsOf: url)
                guard let ttc = PingFangTTCBuilder.build(from: srcData) else {
                    DispatchQueue.main.async {
                        self.working = false
                        self.status = "字体解析失败（需要单字体 ttf/otf/ttc）"
                        mgr.logmsg("[ChineseFont] custom build failed for \(url.lastPathComponent)")
                    }
                    return
                }
                builtSize = ttc.count
                let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                let saveDir = docs.appendingPathComponent("CJKFonts", isDirectory: true)
                try? FileManager.default.createDirectory(at: saveDir, withIntermediateDirectories: true)
                let saved = saveDir.appendingPathComponent("Custom-" + url.deletingPathExtension().lastPathComponent + ".ttc")
                try? ttc.write(to: saved)
                mgr.logmsg("[ChineseFont] custom ttc built \(ttc.count) bytes -> \(saved.lastPathComponent)")
                if !FileManager.default.fileExists(atPath: bk.path),
                   let orig = try? Data(contentsOf: URL(fileURLWithPath: targetPath)),
                   orig.count > ttc.count {
                    try? FileManager.default.createDirectory(at: bk.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try? orig.write(to: bk)
                }
                let res = mgr.lara_overwritefile(target: targetPath, data: ttc)
                ok = res.ok
                msg = res.message
            } catch {
                ok = false
                msg = error.localizedDescription
            }
            DispatchQueue.main.async {
                self.working = false
                if ok {
                    lara_flush_font_caches()
                    self.status = "已应用自定义字体（\(builtSize) 字节 TTC），等待注销生效"
                    mgr.logmsg("[ChineseFont] custom applied: \(msg)")
                    self.showRespringPrompt = true
                } else {
                    self.status = "失败：\(msg)"
                    mgr.logmsg("[ChineseFont] custom failed: \(msg)")
                }
            }
        }
    }

    private func backupURL() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("Fonts/Originals/PingFangUI.ttc")
    }

    private func apply(_ f: (title: String, resource: String, desc: String)) {
        guard !working else { return }
        working = true
        status = "正在应用 \(f.title)…"
        mgr.logmsg("[ChineseFont] apply \(f.title) (\(f.resource))")
        let base = (f.resource as NSString).deletingPathExtension
        let ext = (f.resource as NSString).pathExtension
        guard let url = Bundle.main.url(forResource: base, withExtension: ext) else {
            status = "内置字体缺失：\(f.resource)"
            mgr.logmsg("[ChineseFont] bundle resource missing: \(f.resource)")
            working = false
            return
        }
        let targetPath = target
        let bk = backupURL()
        DispatchQueue.global(qos: .userInitiated).async {
            var ok = false
            var msg = ""
            do {
                let data = try Data(contentsOf: url)
                // back up the original PingFangUI.ttc once (only if it looks original)
                if !FileManager.default.fileExists(atPath: bk.path),
                   let orig = try? Data(contentsOf: URL(fileURLWithPath: targetPath)),
                   orig.count > data.count {
                    try? FileManager.default.createDirectory(at: bk.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try? orig.write(to: bk)
                    mgr.logmsg("[ChineseFont] original backed up (\(orig.count) bytes)")
                }
                let res = mgr.lara_overwritefile(target: targetPath, data: data)
                ok = res.ok
                msg = res.message
            } catch {
                ok = false
                msg = error.localizedDescription
            }
            DispatchQueue.main.async {
                self.working = false
                if ok {
                    lara_flush_font_caches()
                    self.status = "已应用 \(f.title)，等待注销生效"
                    mgr.logmsg("[ChineseFont] applied \(f.title): \(msg)")
                    self.showRespringPrompt = true
                } else {
                    self.status = "失败：\(msg)"
                    mgr.logmsg("[ChineseFont] failed \(f.title): \(msg)")
                }
            }
        }
    }

    private func restoreBackup() {
        let bk = backupURL()
        guard let data = try? Data(contentsOf: bk) else {
            status = "没有原字体备份（重启 iPhone 可恢复默认）"
            return
        }
        status = "正在还原…"
        let targetPath = target
        DispatchQueue.global(qos: .userInitiated).async {
            let res = mgr.lara_overwritefile(target: targetPath, data: data)
            DispatchQueue.main.async {
                if res.ok {
                    lara_flush_font_caches()
                    status = "已还原，等待注销生效"
                    mgr.logmsg("[ChineseFont] restored backup: \(res.message)")
                    showRespringPrompt = true
                } else {
                    status = "还原失败：\(res.message)"
                }
            }
        }
    }
}
