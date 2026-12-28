//
//  ContentView.swift
//  lara
//
//  Created by ruter on 23.03.26.
//

import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var mgr: laramgr
    @ObservedObject private var logger = globallogger
    @AppStorage("selectedMethod") private var selectedmethod: method = .hybrid
    @AppStorage("logsdisplaymode") private var selectedlogsdisplaymode: logsdisplaymode = .toolbar
    @AppStorage("loggerNoBS") private var loggernobs: Bool = true
    
    @State private var showSettings: Bool = false
    @State private var dlingkcache: Bool = false
    @State private var fetchingProfile: Bool = false
    @State private var profileFetchStatus: String = ""
    @Environment(\.scenePhase) private var scenePhase

    // FontSwap: font replacement state
    @State private var fontStatus: String = ""
    @State private var fontWorking = false
    @State private var showFontImporter = false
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
    
    init() {
        globallogger.capture()
    }
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("基于 lara-f2 改造 · 原项目 rooootdev/lara")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("注意：字体替换只在本次开机内生效，重启 iPhone 后恢复系统默认字体，需要重新 Run Exploit → Initialize System 后再应用。")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                AlertsSection
                KRWSection
                FontLinksSection
                ActionsSection
                DebugSection
                InlineLogsSection
            }
            .navigationTitle("FontSwap")
            .toolbar {
                if selectedlogsdisplaymode == .toolbar {
                    Button(action: {
                        mgr.showLogs.toggle()
                    }) {
                        Image(systemName: "terminal")
                    }
                }
                Button(action: {
                    showSettings.toggle()
                }) {
                    Image(systemName: "gear")
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .alert("需要注销生效", isPresented: $showRespringPrompt) {
                Button("立即注销") { mgr.respring() }
                Button("稍后", role: .cancel) { }
            } message: {
                Text("字体已写入并清理字体缓存。注销（Respring）后生效，现在注销吗？")
            }
            .fileImporter(isPresented: $showFontImporter, allowedContentTypes: [.item], allowsMultipleSelection: false) { result in
                if case .success(let urls) = result, let url = urls.first {
                    applyCustomChinese(url: url)
                }
            }
        }
        .onAppear {
            if !mgr.profileReady && !fetchingProfile {
                fetchSignedProfile()
            }
        }
        .onChange(of: scenePhase) { newPhase in
            // When coming back to foreground (e.g. after granting network / Wi-Fi recovered),
            // retry fetching the signed profile instead of showing "unsupported device".
            if newPhase == .active && !mgr.profileReady && !fetchingProfile && !mgr.dsrunning && !profileFetchStatus.hasPrefix("not-found") {
                fetchSignedProfile()
            }
        }
    }

    private func fetchSignedProfile() {
        guard !fetchingProfile else { return }
        fetchingProfile = true
        RemoteProfileUpdater.shared.refreshProfile { ok, status in
            DispatchQueue.main.async {
                offsets_init()
                mgr.profileReady = lara_profile_ready()
                fetchingProfile = false
                profileFetchStatus = status
                print("[profileui] fetch result=\(ok ? 1 : 0) status=\(status) ready=\(mgr.profileReady ? 1 : 0)")
                fflush(stdout)
            }
        }
    }
    
    private var AlertsSection: some View {
        Section {
            if !mgr.hasOffsets {
                PlainAlert(title: "No offsets found!", icon: "exclamationmark.triangle.fill", text: "Kernelcache offsets are missing. Click \"Run Exploit\" and then fetch the offsets.")
            }
        }
    }
    
    private var KRWSection: some View {
        Section {
            LabeledContent(content: {
                if mgr.dsready {
                    Image(systemName: "checkmark.circle")
                } else if mgr.dsrunning {
                    VStack(alignment: .trailing, spacing: 2) {
                        HStack {
                            Text("\(Int(mgr.dsprogress * 100))%")
                            ProgressView()
                        }
                        if !mgr.dsstatus.isEmpty {
                            Text(mgr.dsstatus)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                } else if mgr.dsattempted && mgr.dsfailed {
                    Image(systemName: "xmark.circle")
                }
            }) {
                Button((mgr.dsattempted && mgr.dsfailed) ? "Retry Exploit" : "Run Exploit", action: {
                    offsets_init()
                    mgr.profileReady = lara_profile_ready()
                    mgr.run()
                })
                .disabled(mgr.dsready || mgr.dsrunning || isdebugged() || !mgr.profileReady)
            }
            if mgr.dsrunning {
                Button("Cancel Exploit", role: .destructive) {
                    mgr.cancelRun()
                }
            }
            if !mgr.profileReady && !mgr.dsrunning && !mgr.dsready {
                VStack(alignment: .leading, spacing: 4) {
                    if profileFetchStatus.hasPrefix("not-found") {
                        Text(L("Unsupported device or iOS build: no signed profile available"))
                            .font(.footnote)
                            .foregroundColor(.red)
                        Text(L("This exploit supports iOS 27.0–27.2.1 with a signed profile. Refresh the profile cache or use a supported build."))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    } else if fetchingProfile {
                        Text("正在获取签名配置…").font(.footnote).foregroundColor(.secondary)
                    } else {
                        Text("暂时无法获取签名配置（可能未联网 / 没有网络权限，或网络超时）")
                            .font(.footnote)
                            .foregroundColor(.orange)
                        Text("连上网络后点「重新获取」重试；这不是机型不支持。")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        if !profileFetchStatus.isEmpty {
                            Text(profileFetchStatus).font(.caption2).foregroundColor(.secondary).monospaced()
                        }
                    }
                    Text(String(format: "%@ / %@", String(cString: lara_profile_current_machine()), String(cString: lara_profile_current_build())))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .monospaced()
                    Button(action: { fetchSignedProfile() }) {
                        if fetchingProfile {
                            HStack { Text("获取中…"); ProgressView() }
                        } else {
                            Text("重新获取签名配置")
                        }
                    }
                    .disabled(fetchingProfile)
                }
            } else if !mgr.dsstatus.isEmpty && !mgr.dsready && !mgr.dsrunning {
                Text(mgr.dsstatus)
                    .font(.footnote)
                    .foregroundColor(mgr.dsfailed ? .red : .secondary)
            }
            
            if !mgr.hasOffsets {
                Button {
                    guard !dlingkcache else { return }
                    dlingkcache = true

                    DispatchQueue.global(qos: .userInitiated).async {
                        let fetched = fetchkcache()

                        if fetched {
                            let dlkc = dlkcache()
                            DispatchQueue.main.async {
                                mgr.hasOffsets = dlkc
                                dlingkcache = false
                            }
                            return
                        }

                        DispatchQueue.main.async {
                            mgr.hasOffsets = false
                            dlingkcache = false
                        }
                    }
                } label: {
                    if dlingkcache {
                        HStack {
                            Text("Fetching Kernelcache...")
                            Spacer()
                            ProgressView()
                        }
                    } else {
                        Text("Fetch Kernelcache")
                    }
                }
                .disabled(dlingkcache || !mgr.dsready)
            } else {
                if selectedmethod == .hybrid {
                    LabeledContent(content: {
                        if mgr.vfsready && mgr.sbxready {
                            Image(systemName: "checkmark.circle")
                        } else if mgr.vfsrunning || mgr.sbxrunning {
                            HStack {
                                Text("Running...")
                                ProgressView()
                            }
                        } else if (mgr.vfsattempted && mgr.vfsfailed) || (mgr.sbxattempted && mgr.sbxfailed) {
                            Image(systemName: "xmark.circle")
                        }
                    }) {
                        Button("Initialize System", action: {
                            mgr.vfsinit { _ in
                                mgr.sbxescape()
                            }
                        })
                        .disabled(!mgr.hasOffsets || !mgr.dsready || mgr.vfsrunning || mgr.sbxrunning || (mgr.vfsready && mgr.sbxready))
                    }
                }
                
                // initalize vfs
                if selectedmethod == .vfs {
                    LabeledContent(content: {
                        if mgr.vfsready {
                            Image(systemName: "checkmark.circle")
                        } else if mgr.vfsrunning {
                            HStack {
                                Text("\(Int(mgr.dsprogress * 100))%")
                                ProgressView()
                            }
                        } else if mgr.vfsattempted && mgr.vfsfailed {
                            Image(systemName: "xmark.circle")
                        }
                    }) {
                        Button("Initialize VFS", action: {
                            mgr.vfsinit()
                        })
                        .disabled(!mgr.dsready || mgr.vfsready || mgr.vfsrunning || isdebugged())
                    }
                }
                
                // escape sandbox
                if selectedmethod == .sbx {
                    LabeledContent(content: {
                        if mgr.sbxready {
                            Image(systemName: "checkmark.circle")
                        } else if mgr.sbxrunning {
                            HStack {
                                Text("Running...")
                                ProgressView()
                            }
                        } else if mgr.sbxattempted && mgr.sbxfailed {
                            Image(systemName: "xmark.circle")
                        }
                    }) {
                        Button("Escape Sandbox", action: {
                            mgr.sbxescape()
                        })
                        .disabled(!mgr.dsready || mgr.sbxready || mgr.sbxrunning || isdebugged())
                    }
                }
            }
        } header: {
            HeaderLabel(text: "Kernel Read Write", icon: "externaldrive")
        } footer: {
            if isdebugged() {
                Text("Not available while a debugger is attached.")
            }
        }
    }
    
    private var RCSection: some View {
        Group {
            #if !DISABLE_REMOTECALL
            Section {
                // init remotecall
                LabeledContent(content: {
                    if mgr.rcready {
                        Image(systemName: "checkmark.circle")
                    } else if mgr.rcrunning {
                        HStack {
                            Text("Running...")
                            ProgressView()
                        }
                    } else if mgr.rcfailed {
                        Image(systemName: "xmark.circle")
                    }
                }) {
                    Button("Initalize RemoteCall", action: {
                        mgr.rcinit(process: "SpringBoard", migbypass: false) { success in
                            if success {
                                mgr.logmsg("rc init succeeded!")
                                let pid = mgr.rccall(name: "getpid")
                                mgr.logmsg("remote getpid() returned: \(pid)")
                            } else {
                                mgr.logmsg("rc init failed")
                                mgr.rcfailed = true
                            }
                        }
                    })
                    .disabled(!mgr.dsready || isdebugged() || mgr.rcrunning || mgr.rcready)
                }
                
                // destroy remotecall
                if mgr.rcready {
                    Button("Destroy Remotecall", action: {
                        mgr.rcdestroy()
                    })
                }
            } header: {
                HeaderLabel(text: "RemoteCall", icon: "syringe")
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if let error = mgr.rcLastError ?? mgr.sbProc?.lastError {
                        Text(LF("Error: %@", String(describing: error)))
                            .foregroundColor(.red)
                    }
                    if RemoteCall.isLiveContainerRuntime() && !RemoteCall.isLiveProcessRuntime() {
                        Text("RemoteCall needs a PAC-enabled LiveContainer launch context. The main exploit may still work when RemoteCall is unavailable.")
                    }
                    if isdebugged() {
                        Text("Not available when a debugger is attached.")
                    }
                    Text("RemoteCall is relatively unstable and may not work properly.")
                    if isIOS16() {
                        Text("iOS 16 tip: Open Control Center after tapping Initialize RemoteCall. This significantly improves the success rate and speed.")
                            .fontWeight(.semibold)
                            .foregroundColor(.orange)
                        Text("If initialization fails after about 2 minutes, respring, relaunch Lara, and try again.")
                            .fontWeight(.semibold)
                            .foregroundColor(.red)
                    }
                }
                .font(.footnote)
            }
            #endif
        }
    }
    
    private var ActionsSection: some View {
        Section(header: HeaderLabel(text: "Actions", icon: "wrench.and.screwdriver")) {
            Button("Respring", action: {
                mgr.respring()
            })
            
            Button("Panic!", action: {
                mgr.panic()
            })
            
            if isdebugged() {
                Button("Detach Debugger", action: {
                    exit(0)
                })
            }
        }
    }
    
    private var DebugSection: some View {
        Group {
            if weonadebugbuild_pjbweouttahereexclamationmark {
                if mgr.dsready {
                    Section(header: HeaderLabel(text: "Debug Only", icon: "ant")) {
                        LabeledContent("kernel_base") {
                            Text(String(format: "0x%llx", mgr.kernbase))
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                        LabeledContent("kernel_slide") {
                            Text(String(format: "0x%llx", mgr.kernslide))
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var InlineLogsSection: some View {
        if selectedlogsdisplaymode == .content {
            Section {
                ScrollView {
                    if loggernobs {
                        let combined = logger.logs.joined(separator: "\n")
                        Text(combined)
                            .font(.system(size: 13, design: .monospaced))
                            .lineSpacing(1)
                            .textSelection(.enabled)
                            .onTapGesture {
                                UIPasteboard.general.string = combined
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            }
                    } else {
                        ForEach(Array(logger.logs.enumerated()), id: \.offset) { _, log in
                            Text(log)
                                .font(.system(size: 13, design: .monospaced))
                                .lineSpacing(1)
                                .textSelection(.enabled)
                                .onTapGesture {
                                    UIPasteboard.general.string = log
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                }
                        }
                    }
                }
                .frame(height: 250)
                
                Button("Copy All") {
                    UIPasteboard.general.string = logger.logs.joined(separator: "\n\n")
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                }
                
                Button("Clear") {
                    logger.clear()
                }
                .foregroundColor(.red)
            } header: {
                HeaderLabel(text: "Logs", icon: "terminal")
            }
        }
    }
    // MARK: - FontSwap: single main page linking to font subpages

    @ViewBuilder
    private var FontLinksSection: some View {
        Section {
            NavigationLink(destination: ChineseFontView(mgr: mgr)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("中文字体 (PingFang)").fontWeight(.medium)
                    Text("9 款内置 · 268-face 自动适配 · 支持自定义导入").font(.caption).foregroundStyle(.secondary)
                }
            }
            NavigationLink(destination: LatinFontView(mgr: mgr)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("英文字体 (SFUI)").fontWeight(.medium)
                    Text("10 款内置（lara-fonts）").font(.caption).foregroundStyle(.secondary)
                }
            }
            if !mgr.dsready {
                Text("请先 Run Exploit → Initialize System").font(.footnote).foregroundStyle(.orange)
            }
        } header: {
            HeaderLabel(text: "字体替换", icon: "textformat")
        }
    }

    // MARK: - FontSwap font sections

    private var chineseFontsSectionHeader: some View {
        HeaderLabel(text: "中文字体 (PingFang)", icon: "character.book.closed")
    }

    @ViewBuilder
    private var ChineseFontsSection: some View {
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
                .disabled(fontWorking || !mgr.dsready)
            }
            Button("选择字体文件并应用…") { showFontImporter = true }
                .disabled(fontWorking || !mgr.dsready)
            Text("选任意 .ttf/.otf/.ttc，App 会自动把字体名改成 PingFangUI 的 268 个 face 再替换。")
                .font(.caption).foregroundStyle(.secondary)
        } header: {
            chineseFontsSectionHeader
        } footer: {
            if !mgr.dsready {
                Text("请先 Run Exploit → Initialize System").font(.footnote).foregroundStyle(.orange)
            }
        }
    }

    @ViewBuilder
    private var LatinFontsSection: some View {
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
                .disabled(fontWorking || !mgr.dsready)
            }
        } header: {
            HeaderLabel(text: "英文字体 (SFUI)", icon: "textformat")
        }
    }

    @ViewBuilder
    private var FontToolsSection: some View {
        Section {
            if !fontStatus.isEmpty {
                Text(fontStatus).font(.footnote).foregroundStyle(.secondary)
            }
            Button("清除字体缓存 (fontd)") {
                lara_flush_font_caches()
                fontStatus = "字体缓存已清理"
                mgr.logmsg("[Fonts] cache flush (manual)")
            }
            Button("还原默认中文字体") { restoreChinese() }
            Button("还原默认英文字体") { restoreLatin() }
            Button("Respring") { mgr.respring() }
        } header: {
            HeaderLabel(text: "字体工具", icon: "wrench.and.screwdriver")
        }
    }

    private func chineseBackupURL() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("Fonts/Originals/PingFangUI.ttc")
    }

    private func backupOriginalPingFangIfNeeded(_ newSize: Int) {
        let bk = chineseBackupURL()
        guard !FileManager.default.fileExists(atPath: bk.path),
              let orig = try? Data(contentsOf: URL(fileURLWithPath: pingFangTarget)),
              orig.count > newSize else { return }
        try? FileManager.default.createDirectory(at: bk.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? orig.write(to: bk)
        mgr.logmsg("[Fonts] original PingFang backed up (\(orig.count) bytes)")
    }

    private func applyChinese(_ f: (title: String, resource: String, desc: String)) {
        guard !fontWorking else { return }
        fontWorking = true
        fontStatus = "正在应用 \(f.title)…"
        mgr.logmsg("[Fonts] apply \(f.title) (\(f.resource))")
        let base = (f.resource as NSString).deletingPathExtension
        let ext = (f.resource as NSString).pathExtension
        guard let url = Bundle.main.url(forResource: base, withExtension: ext) else {
            fontStatus = "内置字体缺失：\(f.resource)"
            fontWorking = false
            return
        }
        let target = pingFangTarget
        DispatchQueue.global(qos: .userInitiated).async {
            var ok = false; var msg = ""
            do {
                let data = try Data(contentsOf: url)
                self.backupOriginalPingFangIfNeeded(data.count)
                let res = mgr.lara_overwritefile(target: target, data: data)
                ok = res.ok; msg = res.message
            } catch { msg = error.localizedDescription }
            DispatchQueue.main.async {
                self.fontWorking = false
                if ok {
                    lara_flush_font_caches()
                    self.fontStatus = "已应用 \(f.title)，等待注销生效"
                    mgr.logmsg("[Fonts] applied \(f.title): \(msg)")
                    self.showRespringPrompt = true
                } else {
                    self.fontStatus = "失败：\(msg)"
                    mgr.logmsg("[Fonts] failed \(f.title): \(msg)")
                }
            }
        }
    }

    private func applyCustomChinese(url: URL) {
        guard !fontWorking else { return }
        fontWorking = true
        fontStatus = "正在处理 \(url.lastPathComponent)…"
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
                        self.fontWorking = false
                        self.fontStatus = "字体解析失败（需要单字体 ttf/otf/ttc）"
                    }
                    return
                }
                builtSize = ttc.count
                let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                let saveDir = docs.appendingPathComponent("CJKFonts", isDirectory: true)
                try? FileManager.default.createDirectory(at: saveDir, withIntermediateDirectories: true)
                try? ttc.write(to: saveDir.appendingPathComponent("Custom-" + url.deletingPathExtension().lastPathComponent + ".ttc"))
                self.backupOriginalPingFangIfNeeded(ttc.count)
                let res = mgr.lara_overwritefile(target: target, data: ttc)
                ok = res.ok; msg = res.message
            } catch { msg = error.localizedDescription }
            DispatchQueue.main.async {
                self.fontWorking = false
                if ok {
                    lara_flush_font_caches()
                    self.fontStatus = "已应用自定义字体（\(builtSize) 字节 TTC），等待注销生效"
                    mgr.logmsg("[Fonts] custom applied: \(msg)")
                    self.showRespringPrompt = true
                } else {
                    self.fontStatus = "失败：\(msg)"
                    mgr.logmsg("[Fonts] custom failed: \(msg)")
                }
            }
        }
    }

    private func restoreChinese() {
        let bk = chineseBackupURL()
        guard let data = try? Data(contentsOf: bk) else {
            fontStatus = "没有中文字体备份（重启手机可恢复默认）"
            return
        }
        fontStatus = "正在还原中文字体…"
        let target = pingFangTarget
        DispatchQueue.global(qos: .userInitiated).async {
            let res = mgr.lara_overwritefile(target: target, data: data)
            DispatchQueue.main.async {
                if res.ok {
                    lara_flush_font_caches()
                    fontStatus = "已还原中文字体，等待注销生效"
                    showRespringPrompt = true
                } else {
                    fontStatus = "还原失败：\(res.message)"
                }
            }
        }
    }

    private func applyLatin(_ f: (title: String, resource: String)) {
        guard !fontWorking else { return }
        fontWorking = true
        fontStatus = "正在应用 \(f.title)…"
        mgr.logmsg("[Fonts] apply \(f.title)")
        guard let url = Bundle.main.url(forResource: f.resource, withExtension: "ttf") else {
            fontStatus = "内置字体缺失：\(f.resource)"
            fontWorking = false
            return
        }
        DispatchQueue.global(qos: .userInitiated).async {
            let res = FontOverwriteSafety.backupAndOverwrite(mgr: mgr, target: laramgr.fontpath, sourceURL: url)
            DispatchQueue.main.async {
                self.fontWorking = false
                if res.ok {
                    lara_flush_font_caches()
                    self.fontStatus = "已应用 \(f.title)，等待注销生效"
                    mgr.logmsg("[Fonts] applied \(f.title): \(res.message)")
                    self.showRespringPrompt = true
                } else {
                    self.fontStatus = res.message
                    mgr.logmsg("[Fonts] failed \(f.title): \(res.message)")
                }
            }
        }
    }

    private func restoreLatin() {
        DispatchQueue.global(qos: .userInitiated).async {
            let res = FontOverwriteSafety.restore(mgr: mgr, target: laramgr.fontpath)
            DispatchQueue.main.async {
                if res.ok {
                    lara_flush_font_caches()
                    fontStatus = "已还原英文字体，等待注销生效"
                    showRespringPrompt = true
                } else {
                    fontStatus = res.message
                }
            }
        }
    }
}



#Preview {
    ContentView()
        .environmentObject(laramgr())
}
