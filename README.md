# IPA Keyboard

一个按 iOS 原生键盘 1:1 复刻布局与配色、并支持自定义背景照片 + 高斯模糊的 iOS 键盘扩展。
词典完全来自系统 `UILexicon`，构建产物为**无需证书/签名**的 IPA（GitHub Actions macOS Runner 构建），可自行签名安装。

![浅色](Design/preview-light.png)

## 功能

- **原生级布局**：iPhone 竖屏 43pt 键高 / 12pt 行距 / 6pt 键距 / 3pt 边距 / 44pt 候选栏，
  横屏 33pt 键高 / 8pt 行距 / 162pt 高度；QWERTY、`123`、`#+=` 以及 numberPad / decimalPad / phonePad
  数字键盘的排列、键宽与原生一致（含第二行半键偏移、第三行加宽字母、底部 123/🌐/空格/return 比例）。
- **原生级外观**：浅色白键 + 灰底 + 灰色功能键，深色 `#1C1C1E` 底 + 灰键；5pt 连续圆角、按键投影、
  按下高亮、按键气泡、Shift 三态（小写 / 首字母大写 / Caps Lock）、地球键、返回键标题随 `returnKeyType` 变化。
- **自定义背景**：从相册选图或粘贴剪贴板图片，背景铺满整个键盘（含 Home Indicator 区域），
  高斯模糊 **0–40pt** 可调；按键变为半透明材质，浅色/深色各有一套遮罩与文字颜色。
- **UILexicon 词典**：候选栏按当前单词前缀展示系统补充词典（联系人姓名、文本替换快捷词）匹配项；
  空格键按原生行为展开「文本替换」快捷词；双击空格插入「. 」；自动首字母大写。
- **中文拼音全键盘**：独立的「IPA 拼音」键盘扩展（`PrimaryLanguage = zh-Hans`），与英文键盘在系统里
  并列，用 🌐 原生切换；26 键全键盘 + 拼音组合：输入字母后在候选栏显示拼音与候选
  （单字按常用度排序、常用词优先，如 `nihao → 你好`、`shijie → 世界`），空格 / 点候选 / 回车提交，
  退格删除拼音；Shift 直接输入英文；数字层标点为中文标点。词库 `pinyin.json` 随扩展内置。
- **两个设置入口**：
  - App 内：极简黑白灰页面，只有键盘预览、图标按钮（选图 / 复制 / 删除）、模糊滑杆与震动开关；
  - 键盘内：长按 🌐（键盘列表只有一个时地球键隐藏，此时长按空格）打开设置面板，
    选照片 / 粘贴 / 调模糊 / 恢复原生 —— 自签没有 App Group 也能完整使用。

## 视觉

- App 页面极简：纯黑白灰（AccentColor 也是黑白），**没有任何说明性文案**——只有键盘预览与控件。
- 键盘本体严格使用原生配色（浅色 / 深色），只有自定义照片背景时才出现照片本身的颜色。
- App 图标沿用 MI Island 项目的图标（黑色字形，已去 alpha）。

## 目录

```
Sources/Shared       布局、几何、主题、按键、候选栏、背景模糊、设置面板（App 与扩展共用）
Sources/KeyboardApp  SwiftUI 设置 App + 全屏外观/面板预览（CI 截图校验用）
Sources/KeyboardExt  UIInputViewController、UILexicon 封装
.github/workflows    macOS Runner 构建未签名 IPA + 模拟器截图
```

## 构建

推送 `main` 触发 `Build Unsigned IPA`：

1. `xcodegen generate`
2. `xcodebuild archive`（`CODE_SIGNING_ALLOWED=NO`，Release，generic iOS）
3. 打包 `Payload/IPAKeyboard.app` → `IPAKeyboard-1.0-unsigned.ipa`
4. 校验无 `_CodeSignature` / `embedded.mobileprovision` / `CodeResources` / `SC_Info`

模拟器任务会安装 App 并截取浅色、深色、图片背景、图片+深色、候选栏、键盘设置面板与 App 设置页，产物见 Actions artifacts。

## 安装与启用

1. 用 TrollStore / AltStore / Sideloadly 等自签安装 `IPAKeyboard-1.0-unsigned.ipa`；
2. 设置 › 通用 › 键盘 › 键盘 › 添加新键盘 › 键盘；
3. 点按「键盘」开启「允许完全访问」（用于读取相册/剪贴板图片；不联网、不采集输入）；
4. 任意输入框长按 🌐 切换。

## 设置存储说明

- 优先使用 App Group `group.com.tipcyti.ipakeyboard`：App 与键盘共享背景图与模糊度，App 内改完即同步。
- 自签环境通常拿不到 App Group（免费证书不支持该能力），此时：
  - 直接在键盘里设置：长按 🌐 →「键盘设置」→ 选照片 / 粘贴 / 调模糊；
  - 或在 App 里选好图后点「复制背景到剪贴板」，再到键盘面板里「粘贴」——不需要 App Group。

## 已知限制

- 英文 QWERTY 键盘（含数字/符号层与数字键盘），不含拼音、九宫格等中文输入法。
- 仅 iPhone（`TARGETED_DEVICE_FAMILY = 1`），iPad 上以兼容模式运行。
- 若签名工具不注入 `group.com.tipcyti.ipakeyboard`，App 与键盘各自保存设置（App 会明确提示）。
- 候选栏完全由 `UILexicon` 驱动：设备上没有联系人姓名或文本替换条目时，候选栏为空属正常。
- 扩展需要「允许完全访问」才能从相册/剪贴板取图；不开启时键盘仍可正常打字（原生外观）。

## 隐私

键盘不发起任何网络请求，不上传、不记录输入内容；`UILexicon` 只在本机内存中读取。
完全访问仅用于相册与剪贴板取图。

## 说明

本项目复刻的是 iOS 原生键盘的**布局与视觉**，所有按键、图标均由系统字体与 SF Symbols 绘制，
不包含 Apple 的任何素材文件。仅用于自测与个人使用，无法上架 App Store。
