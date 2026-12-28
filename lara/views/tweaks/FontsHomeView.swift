//
//  FontsHomeView.swift
//  FontSwap
//  Single page: Chinese (PingFangUI) + Latin (SFUI) font replacement, with previews.
//

import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct FontsHomeView: View {
    @ObservedObject var mgr: laramgr
    @State private var status: String = ""
    @State private var working = false
    @State private var showImporter = false
    @State private var showRespringPrompt = false

    private let pingFangTarget = "/System/Library/PrivateFrameworks/FontServices.framework/CorePrivate/PingFangUI.ttc"

    private let chineseFonts: [(title: String, resource: String, desc: String)] = [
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

    private let latinFonts: [(title: String, resource: String)] = [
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
        NavigationStack {
            List {
                Section {
                    if mgr.dsready {
                        Text("已激活：可以直接替换字体").font(.footnote).foregroundStyle(.green)
                    } else {
                        Text("请先在第一个页签 Run Exploit → Initialize System").font(.footnote).foregroundStyle(.orange)
                    }
                    Text(status.isEmpty ? "就绪" : status).font(.footnote).foregroundStyle(.secondary)
                }

                Section {
                    Text("注意：字体替换只在本次开机内生效。重启 iPhone 后会恢复系统默认字体，需要重新 Run Exploit → Initialize System 后再应用。")
                        .font(.footnote)
                        .foregroundStyle(.red)
                }

                Section {
                    ForEach(chineseFonts, id: \.resource) { f in
                        Button { applyChinese(f) } label: {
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
                    Button("选择字体文件并应用…") { showImporter = true }
                        .disabled(working || !mgr.dsready)
                    Text("选任意 .ttf/.otf/.ttc，App 会自动把字体名改成 PingFangUI 的 268 个 face 再替换。")
                        .font(.caption).foregroundStyle(.secondary)
                } header: {
                    Text("中文字体 (PingFang)")
                }

                Section {
                    ForEach(latinFonts, id: \.resource) { f in
                        Button { applyLatin(f) } label: {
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
                    Button("清除字体缓存 (fontd)") {
                        lara_flush_font_caches()
                        status = "字体缓存已清理"
                        mgr.logmsg("[Fonts] cache flush (manual)")
                    }
                    Button("还原默认中文字体") { restoreChinese() }
                    Button("还原默认英文字体") {
                        DispatchQueue.global(qos: .userInitiated).async {
                            let res = FontOverwriteSafety.restore(mgr: mgr, target: laramgr.fontpath)
                            DispatchQueue.main.async {
                                if res.ok {
                                    lara_flush_font_caches()
                                    status = "已还原英文字体，等待注销生效"
                                    showRespringPrompt = true
                                } else {
                                    status = res.message
                                }
                            }
                        }
                    }
                    Button("Respring") { mgr.respring() }
                } header: {
                    Text("工具")
                }
            }
            .navigationTitle("FontSwap")
            .alert("需要注销生效", isPresented: $showRespringPrompt) {
                Button("立即注销") { mgr.respring() }
                Button("稍后", role: .cancel) { }
            } message: {
                Text("字体已写入并清理字体缓存。注销（Respring）后生效，现在注销吗？")
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.item], allowsMultipleSelection: false) { result in
                if case .success(let urls) = result, let url = urls.first {
                    applyCustomChinese(url: url)
                }
            }
        }
    }

    // MARK: - Chinese

    private func backupURL() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("Fonts/Originals/PingFangUI.ttc")
    }

    private func backupOriginalIfNeeded(_ maxSource: Int, target: String) {
        let bk = backupURL()
        guard !FileManager.default.fileExists(atPath: bk.path),
              let orig = try? Data(contentsOf: URL(fileURLWithPath: target)),
              orig.count > maxSource else { return }
        try? FileManager.default.createDirectory(at: bk.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? orig.write(to: bk)
        mgr.logmsg("[Fonts] original PingFang backed up (\(orig.count) bytes)")
    }

    private func applyChinese(_ f: (title: String, resource: String, desc: String)) {
        guard !working else { return }
        working = true
        status = "正在应用 \(f.title)…"
        mgr.logmsg("[Fonts] apply \(f.title) (\(f.resource))")
        let base = (f.resource as NSString).deletingPathExtension
        let ext = (f.resource as NSString).pathExtension
        guard let url = Bundle.main.url(forResource: base, withExtension: ext) else {
            status = "内置字体缺失：\(f.resource)"
            working = false
            return
        }
        let target = pingFangTarget
        DispatchQueue.global(qos: .userInitiated).async {
            var ok = false; var msg = ""
            do {
                let data = try Data(contentsOf: url)
                backupOriginalIfNeeded(data.count, target: target)
                let res = mgr.lara_overwritefile(target: target, data: data)
                ok = res.ok; msg = res.message
            } catch { msg = error.localizedDescription }
            DispatchQueue.main.async {
                self.working = false
                if ok {
                    lara_flush_font_caches()
                    self.status = "已应用 \(f.title)，等待注销生效"
                    mgr.logmsg("[Fonts] applied \(f.title): \(msg)")
                    self.showRespringPrompt = true
                } else {
                    self.status = "失败：\(msg)"
                    mgr.logmsg("[Fonts] failed \(f.title): \(msg)")
                }
            }
        }
    }

    private func applyCustomChinese(url: URL) {
        guard !working else { return }
        working = true
        status = "正在处理 \(url.lastPathComponent)…"
        mgr.logmsg("[Fonts] custom import \(url.lastPathComponent)")
        let target = pingFangTarget
        DispatchQueue.global(qos: .userInitiated).async {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            var ok = false; var msg = ""; var builtSize = 0
            do {
                let srcData = try Data(contentsOf: url)
                guard let ttc = PingFangTTCBuilder.build(from: srcData) else {
                    DispatchQueue.main.async {
                        self.working = false
                        self.status = "字体解析失败（需要单字体 ttf/otf/ttc）"
                    }
                    return
                }
                builtSize = ttc.count
                let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                let saveDir = docs.appendingPathComponent("CJKFonts", isDirectory: true)
                try? FileManager.default.createDirectory(at: saveDir, withIntermediateDirectories: true)
                try? ttc.write(to: saveDir.appendingPathComponent("Custom-" + url.deletingPathExtension().lastPathComponent + ".ttc"))
                backupOriginalIfNeeded(ttc.count, target: target)
                let res = mgr.lara_overwritefile(target: target, data: ttc)
                ok = res.ok; msg = res.message
            } catch { msg = error.localizedDescription }
            DispatchQueue.main.async {
                self.working = false
                if ok {
                    lara_flush_font_caches()
                    self.status = "已应用自定义字体（\(builtSize) 字节 TTC），等待注销生效"
                    mgr.logmsg("[Fonts] custom applied: \(msg)")
                    self.showRespringPrompt = true
                } else {
                    self.status = "失败：\(msg)"
                    mgr.logmsg("[Fonts] custom failed: \(msg)")
                }
            }
        }
    }

    private func restoreChinese() {
        let bk = backupURL()
        guard let data = try? Data(contentsOf: bk) else {
            status = "没有中文字体备份（重启手机可恢复默认）"
            return
        }
        status = "正在还原中文字体…"
        let target = pingFangTarget
        DispatchQueue.global(qos: .userInitiated).async {
            let res = mgr.lara_overwritefile(target: target, data: data)
            DispatchQueue.main.async {
                if res.ok {
                    lara_flush_font_caches()
                    status = "已还原中文字体，等待注销生效"
                    showRespringPrompt = true
                } else {
                    status = "还原失败：\(res.message)"
                }
            }
        }
    }

    // MARK: - Latin

    private func applyLatin(_ f: (title: String, resource: String)) {
        guard !working else { return }
        working = true
        status = "正在应用 \(f.title)…"
        mgr.logmsg("[Fonts] apply \(f.title)")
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
                    mgr.logmsg("[Fonts] applied \(f.title): \(res.message)")
                    self.showRespringPrompt = true
                } else {
                    self.status = res.message
                    mgr.logmsg("[Fonts] failed \(f.title): \(res.message)")
                }
            }
        }
    }
}
