# 设计素材

- `icon-1024.png`：App 图标（由 `make_icons.py` 生成，纯代码绘制，可复现）。
- `preview-light.png` / `preview-dark.png`：浅色、深色原生外观（模拟器实拍）。
- `preview-image.png` / `preview-image-dark.png`：自定义照片背景 + 高斯模糊。
- `preview-candidates.png`：UILexicon 候选栏（演示词条）。
- `preview-panel.png`：键盘内设置面板（含实时模糊预览）。
- `settings.png`：App 设置页。

截图由 `.github/workflows/build.yml` 的 simulator 任务在 iPhone 16 模拟器上自动生成，
对应实现即 `Sources/Shared` 中的同一套 `KeyboardView`，因此与键盘扩展的显示逐像素一致。
