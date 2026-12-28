//
//  FontsHomeView.swift
//  FontSwap
//

import SwiftUI

struct FontsHomeView: View {
    @ObservedObject var mgr: laramgr

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink(destination: ChineseFontView(mgr: mgr)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("中文字体").fontWeight(.medium)
                            Text("替换 PingFangUI.ttc · 9 款内置 + 自定义导入").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    NavigationLink(destination: LatinFontView(mgr: mgr)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("英文字体").fontWeight(.medium)
                            Text("替换 SFUI.ttf · 10 款内置").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("系统字体替换")
                }

                Section {
                    Button("清除字体缓存 (fontd)") {
                        lara_flush_font_caches()
                        mgr.logmsg("[Fonts] cache flush (manual)")
                    }
                    Button("Respring") { mgr.respring() }
                }

                Section {
                    if mgr.dsready {
                        Text("已激活：可以直接替换字体").font(.footnote).foregroundStyle(.green)
                    } else {
                        Text("请先在第一个页签 Run Exploit → Initialize System").font(.footnote).foregroundStyle(.orange)
                    }
                } header: {
                    Text("状态")
                }
            }
            .navigationTitle("字体")
        }
    }
}
