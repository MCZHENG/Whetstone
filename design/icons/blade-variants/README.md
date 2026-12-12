# 砺刃主题 · 三款变体

这是「砺石」启动图标的第二组候选，三款都围绕**刀刃与磨石的瞬间**展开，与上一组的 A 款（双刃 V 形）思路不同。

> 当前 APP 仍在用 B 款「明眸」，本组**未覆盖**任何现有图标。

## 三款方案

| 编号 | 名称 | 构图 | 气质 | 适合 |
|---|---|---|---|---|
| 1 | 单刃斜磨 | 一把刀刃斜压在磨石上，接触点迸出火花 | 动势最强，最直接表达「磨砺」 | 想要画面有力量感 |
| 2 | 磨石轮 | 圆形磨石轮与刀刃相切，火花沿切线飞出 | 工艺感、精密感 | 想突出训练/打磨的过程 |
| 3 | 刃锋向上 | 刀刃自磨石中直立升起，两侧对称火花 | 徽章感、最规整 | 想要品牌符号，48px 辨识度最高 |

## 规格

与上一组完全一致：512×512 画布、112 圆角、主体收在中心 Ø338 安全区；背景 `#4C1D95 → #312E81`；刀刃银紫渐变，火花 `#FBBF24 / #F59E0B / #FFD166`。三款均已渲染检查 48px 启动器尺寸，无糊成一团或裁切。

## 文件结构

```
blade-variants/
├── blade-1-diagonal.svg / blade-2-wheel.svg / blade-3-upright.svg
├── preview-blade-3.png
├── blade-1/ ic_launcher-512.png + mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png
├── blade-2/ 同上
└── blade-3/ 同上
```

## 换用方法

选定后把对应目录下的五档 PNG 覆盖到 `android/app/src/main/res/mipmap-<密度>/ic_launcher.png`，然后：

```bash
flutter build apk --release --target-platform android-arm64
```

当前图标备份在 `backup/mipmap-before-icon-b-20261205-144433/`，可随时回退。
