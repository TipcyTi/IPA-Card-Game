# 设计素材

- `icon-1024.png`：App 图标，沿用 MI Island 项目的图标（黑底白色字形，已去 alpha，1024×1024）。
- `preview-light.png` / `preview-dark.png`：浅色、深色原生外观（模拟器实拍）。
- `preview-image.png` / `preview-image-dark.png`：自定义照片背景 + 高斯模糊。
- `preview-candidates.png`：UILexicon 候选栏（演示词条）。
- `preview-chinese.png`：中文拼音键盘（拼音 + 候选）。
- `preview-panel.png`：键盘内设置面板（极简黑白灰，含实时模糊预览）。
- `settings.png`：App 设置页（极简黑白灰）。

截图由 `.github/workflows/build.yml` 的 simulator 任务在 iPhone 16 模拟器上自动生成，
对应实现即 `Sources/Shared` 中的同一套 `KeyboardView`，因此与键盘扩展的显示逐像素一致。
