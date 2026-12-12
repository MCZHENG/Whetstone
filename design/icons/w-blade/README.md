# 双刃拼 W · 三款图标

用户指出最初「双刃」的设计意图是拼出 **W**（Whetstone / 砺石）。这一组三款全部按该方向创作：**刀刃本身就是 W 的两笔**，而不是把 W 刻在石头上。

> **当前状态（2026-12-05）**：本组 **2 号「刃影 W」** 已被选用并覆盖到 `android/app/src/main/res/mipmap-*/ic_launcher.png`，随 release 包出包。底色已按原图标实测值改为亮紫 `#5445E6 → #773BEC`（原深紫版备份在 `backup/mipmap-before-w-color-20261205-150917/`）；更早的 B 款备份在 `backup/mipmap-before-w-shadow-20261205-145800/`。

## 三款方案

| 编号 | 名称 | 做法 | 特点 |
|---|---|---|---|
| 1 | 双刃拼 W | 两把 V 形刀刃首尾相接，直接拼出 W，底部压在磨刀石上 | 最直白，48px 下 W 最清晰 |
| 2 | 刃影 W | 两道错位叠放的 W 形刀刃，一实一虚形成刃影 | 有层次、有打磨的速度感 |
| 3 | 磨带 W | 一条斜向磨石带横穿画面，刀刃 W 压在其上，火花沿接触点飞出 | 动势最强，构图最不呆板 |

## 规格

512×512 画布、112 圆角、主体收在 Ø338 安全区；背景 `#4C1D95 → #312E81`；刀刃银紫渐变，火花 `#FBBF24 / #F59E0B / #FFD166`。三款均已渲染检查 48px 启动器尺寸，W 可辨认、无裁切。

## 文件结构

```
w-blade/
├── w-1-twin.svg / w-2-shadow.svg / w-3-band.svg
├── preview-w-blade-3.png
├── w-1/ ic_launcher-512.png + mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png
├── w-2/ 同上
└── w-3/ 同上
```

## 换用方法

选定后把对应目录下的五档 PNG 覆盖到 `android/app/src/main/res/mipmap-<密度>/ic_launcher.png`，再执行：

```bash
flutter build apk --release --target-platform android-arm64
```

当前图标备份在 `backup/mipmap-before-icon-b-20261205-144433/`。
