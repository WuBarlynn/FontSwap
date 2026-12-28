# FontSwap

iOS 27（27.0–27.2.1）系统字体替换工具：**中文字体（PingFang UI）+ 英文字体（SFUI）一键替换**，自带字体库。

> 本项目**基于 [lara-f2](https://github.com/Ping-2o/lara-f2)（fork 自 [rooootdev/lara](https://github.com/rooootdev/lara)）改造**，把其中「字体替换」相关能力抽出来做成独立 App，并新增中文系统字体（PingFang）替换、字体库、字体缓存清理等。

## 功能

- **Run Exploit / Initialize System**（沿用 lara-f2 的 libkrw 数据型内核读写 + VFS/SBX）
- **中文字体**：一键替换 `/System/Library/PrivateFrameworks/FontServices.framework/CorePrivate/PingFangUI.ttc`
  - 内置 9 款中文字体（均为 268 个 PingFangUI face 的 TTC，直接覆盖即可生效）
  - **自定义导入**：选任意 `.ttf/.otf/.ttc`，App 内自动把字体名重写成 PingFangUI 的 268 个 face、组装成 TTC 后替换
  - 备份原版 / 还原 / 清除字体缓存（kill fontd）/ Respring
- **英文字体**：一键替换 `SFUI.ttf`，内置 lara-fonts 的 10 款英文字体，可还原默认
- 替换后自动清除字体缓存并 respring；重启设备恢复原字体

## 内置字体库

### 中文字体（PingFangUI 268-face TTC）

| 字体 | 来源 / 授权 |
|---|---|
| 975圆体 (LXGW 975 Yuan) | lxgw/975Yuan · OFL-1.1 |
| 资源圆体 (Resource Han Rounded) | CyanoHao/Resource-Han-Rounded · OFL-1.1 |
| KirakaraMaru | feiyangjun-1/KirakaraMaru（寒蝉全圆体系）· OFL-1.1 |
| 站酷快乐体 ZCOOL KuaiLe | Google Fonts · OFL-1.1 |
| 得意黑 Smiley Sans | atelier-anchor/smiley-sans · OFL-1.1 |
| 霞鹜漫黑 LXGW Marker Gothic | lxgw/LxgwMarkerGothic · OFL-1.1 |
| 最像素 Zpix | SolidZORO/zpix-pixel-font · OFL-1.1 |
| 马善政楷书 Ma Shan Zheng | Google Fonts · OFL-1.1 |
| 站酷小薇 ZCOOL XiaoWei | Google Fonts · OFL-1.1 |

### 英文字体（SFUI.ttf，来自 [rooootdev/larafonts](https://github.com/rooootdev/larafonts)）

Chococooky、Comic Sans MS、DejaVu Sans Condensed / Sans Mono / Serif、Fira Sans Regular、Go Mono、Go Regular、QuickSand、Segoe UI

## 用法

1. 签名安装 IPA（自签 / 企业证书 / TrollStore 等均可）
2. 打开 App → 第一个页签 **Run Exploit** → 成功后 **Initialize System**（等 `sandbox escape ready!` / `vfs ready!`）
3. 第二个页签 **字体**：
   - **中文字体** → 点内置字体或「选择字体文件并应用…」
   - **英文字体** → 点内置字体
4. App 会自动写文件 → 清 fontd 缓存 → 弹窗确认后 respring
5. **注意：字体替换只在本次开机内生效——重启 iPhone 后自动恢复系统默认字体**，需要重新 Run Exploit → Initialize System 再应用。想立刻恢复原字体可点「还原默认中文字体 / 英文字体」

## 相对 lara-f2 的改动

- 新增「中文字体 (PingFang)」页面：`ChineseFontView.swift`
  - 定位并替换 `PingFangUI.ttc`（268 个 face：Text/Display/Watch × SC/TC/HK/MO/JA × 9 字重）
  - 新增 `PingFangTTCBuilder.swift`：纯 Swift 在 App 内把任意 TTF/OTF 生成 268-face PingFangUI 兼容 TTC
  - 修复字体校验 bug（issue #133）：VFS 写入会零填充到原大小，原 `check != sourceData` 必失败，改为前缀比较
- 新增「英文字体」页面：`LatinFontView.swift`，把 lara-fonts 内置进 App
- 内置 9 款中文字体（`lara/other/chinesefonts/`）与 10 款英文字体（`lara/other/latinfonts/`）
- 主界面精简为 Run Exploit / 字体 两个页签（Tweaks 页换为字体入口）
- 修复（来自 lara-f2 上游 issue 的本地补丁）：
  - `libkrw.m`：socket carrier 建立后释放 ANE 后端，避免 RemoteCall 触发 AppleH16ANEInterface MTE tag check fault 重启（issue #140）；回前台重开 ANE 再释放
  - `offsets_profile.m`：24B156 的 PTOV 内核指针 top16==0xffff 但 bit41=0，不再被 42-bit sign-extend 误伤（issue #5）
  - 日志同时写 `lara_keep.log`（重启 App 不丢）
  - `probeChineseFontPaths` 字体路径探测（仅调试用）

## 构建

需要 macOS + Xcode（含 iOS SDK）。

```bash
xcodebuild -project lara.xcodeproj -target lara -configuration Release -sdk iphoneos \
  SYMROOT=build/build OBJROOT=build/obj build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  PRODUCT_BUNDLE_IDENTIFIER=com.wubarlynn.fontswap
```

说明：若本机 Xcode 未安装 iOS 模拟器运行时，`actool` 编译 `media.xcassets` 会报 “No available simulator runtimes”。可临时把 `lara/other/media.xcassets` 移开构建，再从未签名参考包里拷回 `Assets.car` + 两个 AppIcon png 并补 `Info.plist` 的 `CFBundleIcons` 字段（本仓库的 IPA 即这样产出）。

## 致谢 / 引用

- **[lara-f2](https://github.com/Ping-2o/lara-f2)** — Ping-2o 及贡献者：签名 profile offsets、libkrw F2 后端、ANE F2 利用链、RemoteCall、VFS/SBX、中文本地化等。本项目直接基于其源码改造。
- **[lara](https://github.com/rooootdev/lara)** — rooootdev 及贡献者（内核利用、tweaks、文件管理等）。
- **[larafonts](https://github.com/rooootdev/larafonts)** — 内置英文字体来源。
- 字体作者：lxgw（975圆体、霞鹜漫黑）、CyanoHao（资源圆体）、feiyangjun-1（KirakaraMaru）、atelier-anchor（得意黑）、ZCOOL / Google Fonts 等。各字体按 SIL OFL 1.1 分发。
- 上游 lara-f2 的 Credits：Terminus / Revealer team、Cyanide、Fluidity、Cylinder-Reborn、ChOma/XPF、libgrabkernel2、dirtyZero 等（详见 lara-f2 README 与 `lara/licenses/`）。

## 许可

本项目沿用上游 **GNU Affero General Public License v3.0**（见 [LICENSE](LICENSE)）；Terminus 派生部分为 GPL-3.0，Cyanide 派生部分为 AGPL-3.0，其他第三方组件见 `lara/licenses/`。字体文件按各自授权（主要为 SIL OFL 1.1）分发。

## 免责声明

仅供学习与安全研究使用，仅用于你拥有或获授权测试的设备。内核读写工具可能导致 panic、重启或数据损坏；替换系统字体会修改系统分区（内存级，重启恢复），请自行承担风险。
