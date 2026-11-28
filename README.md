# IPA Keyboard

一个按 iOS 原生键盘 1:1 复刻布局与配色、并支持自定义背景照片 + 高斯模糊的 iOS 键盘扩展。
词典来自系统 `UILexicon`，构建产物为**无需证书/签名**的 IPA，可自行签名安装。

## 功能

- **原生级布局**：iPhone 竖屏 43pt 键高 / 12pt 行距 / 6pt 键距，横屏 33pt 键高 / 162pt 键盘高度；
  QWERTY、`123`、`#+=`、九宫格数字键盘（numberPad / decimalPad / phonePad）与原生一致排列。
- **原生级外观**：浅色白键 + 灰底 + 灰色功能键，深色 `#1C1C1E` 底 + 灰键；按键圆角、投影、
  按下高亮、按键气泡、Shift / Caps Lock、地球键、返回键标题随 `returnKeyType` 变化。
- **自定义背景**：从相册选图（或粘贴剪贴板图片），背景铺满键盘，可调 **0–40pt 高斯模糊**；
  按键变为半透明材质，浅色/深色各自有一套遮罩，保证文字可读。
- **UILexicon 词典**：候选栏按当前单词前缀展示系统补充词典（联系人姓名、文本替换快捷词）匹配项，
  空格键按原生行为展开「文本替换」快捷词；双击空格插入「. 」。
- **两处设置入口**：App 内设置（App Group 可用时自动同步）+ 键盘内长按 🌐 打开的设置面板
  （自签无 App Group 时也可完整使用）。

## 目录

```
Sources/Shared       键盘布局、几何、主题、按键、候选栏、背景模糊（App 与扩展共用）
Sources/KeyboardApp  SwiftUI 设置 App + 全屏外观预览（截图校验用）
Sources/KeyboardExt  UIInputViewController、UILexicon 封装、键盘内设置面板
.github/workflows    macOS Runner 构建未签名 IPA + 模拟器截图
```

## 构建

推送 `main` 触发 `Build Unsigned IPA`：

1. `xcodegen generate`
2. `xcodebuild archive`（`CODE_SIGNING_ALLOWED=NO`）
3. 打包 `Payload/IPAKeyboard.app` → `IPAKeyboard-1.0-unsigned.ipa`
4. 校验无 `_CodeSignature` / `embedded.mobileprovision` / `CodeResources` / `SC_Info`

模拟器任务会安装 App 并截取浅色、深色、图片背景与候选栏状态，产物见 Actions artifacts。

## 安装与启用

1. 用 TrollStore / AltStore / Sideloadly 等自签安装 `IPAKeyboard-1.0-unsigned.ipa`；
2. 设置 › 通用 › 键盘 › 键盘 › 添加新键盘 › 键盘；
3. 点按「键盘」开启「允许完全访问」（用于读取相册/剪贴板图片；不联网、不采集输入）；
4. 任意输入框长按 🌐 切换。

## 设置存储说明

- 优先使用 App Group `group.com.tipcyti.ipakeyboard`：App 与键盘共享背景图与模糊度，App 内改完即同步。
- 自签环境通常拿不到 App Group（免费证书不支持），此时 App 会提示「App Group 未连接」，
  请**长按键盘上的 🌐** 打开「键盘设置」：选照片 / 粘贴图片 / 调模糊 / 恢复原生，全部在键盘内完成。

## 隐私

键盘不发起任何网络请求，不上传、不记录输入内容；`UILexicon` 只在本机内存中读取。完全访问仅用于相册与剪贴板取图。

## 说明

本项目复刻的是 iOS 原生键盘的**布局与视觉**，所有按键、图标均由系统字体与 SF Symbols 绘制，
不包含 Apple 的任何素材文件。仅用于自测与个人使用，无法上架 App Store。
