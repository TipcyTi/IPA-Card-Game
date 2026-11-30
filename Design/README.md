# Design

- `icon-1024.png` — 图标母版，1024×1024，RGB 无透明通道，由 `make_icon.py` 生成
- `preview-home.png` / `preview-prep.png` / `preview-battle.png` / `preview-result.png` / `preview-settings.png` — iPhone 16 模拟器实拍（GitHub Actions `simulator` job 输出）
- `make_icon.py` — 用 Pillow 绘制双卡叠放图标；同时写入 `Sources/App/Assets.xcassets/AppIcon.appiconset/Icon-1024.png`

重新生成图标：

```bash
python Design/make_icon.py
```

依赖 Pillow 与系统中文字体（Windows: 微软雅黑 / 黑体）。
