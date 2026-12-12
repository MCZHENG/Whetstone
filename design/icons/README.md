# 砺石 · 三款启动图标候选

本目录提供三款贴合「砺石」定位的启动图标，均为**手工绘制的矢量源稿**（非 AI 生成、无水印），可直接编辑、可无损缩放。

> **当前状态（2026-12-05）**：最终选用 `w-blade/w-2` **「刃影 W」**（双刃拼 W 方向）并覆盖到 `android/app/src/main/res/mipmap-*/ic_launcher.png`，随 release 包一起出包。改动前的 B 款图标备份在 `backup/mipmap-before-w-shadow-20261205-145800/`，更早的原版备份在 `backup/mipmap-before-icon-b-20261205-144433/`。其余 8 款候选均保留在本目录，随时可换。
>
> 另有一组「砺刃」主题变体（单刃斜磨 / 磨石轮 / 刃锋向上），见 `blade-variants/README.md`。
>
> 还有一组按最初「双刃拼 W」意图创作的变体（双刃拼 W / 刃影 W / 磨带 W），见 `w-blade/README.md`。

## 三款方案对比

| 方案 | 名称 | 核心意象 | 气质 | 推荐场景 |
|---|---|---|---|---|
| A | 砺刃 · 精修写实 | 磨刀石 + 双刀 + 火花 | 延续现有图标，更精致利落 | 想平稳升级、用户已认得旧图标 |
| B | 明眸 · 训练本质 | 眼睛 + 同心虹膜 + 瞳孔火花 | 直观表达「练眼/专注/速读」 | 想让新用户一眼看懂 APP 用途 |
| C | 磨砺 · 极简几何 | 石牌 + 白刻 W + 金色火花 + 轨道 | 现代、克制、品牌感强 | 想做长期品牌，配合 Whetstone 安装名 |

## 设计规格（三款统一）

- 画布：`512 × 512`，圆角半径 `112`（对应 Android 启动器圆角方形）
- 安全区：主体图形收在中心 `Ø338` 圆内（自适应图标 mask 安全区），不被裁切
- 背景：`#4C1D95 → #312E81` 对角渐变，与首页 Hero 深色紫色一致
- 强调：`#FBBF24 / #F59E0B / #FFD166` 金色火花，`#E0E7FF / #C7D2FE` 浅紫高光
- 小尺寸优化：48px 下只保留大色块与轮廓，去掉细碎装饰
- 字体：无（图标不依赖字体，避免不同设备字形差异）

## 文件结构

```
design/icons/
├── concept-a-spark.svg          # A 款矢量源稿（可编辑）
├── concept-b-focus.svg          # B 款矢量源稿
├── concept-c-monogram.svg       # C 款矢量源稿
├── preview-3-concepts.png       # 三联对比图（含 48px 实机尺寸）
├── concept-a/
│   ├── ic_launcher-512.png      # 应用市场 / 高清预览
│   └── mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png
├── concept-b/ ...（同上）
└── concept-c/ ...（同上）
```

各密度尺寸：`48 / 72 / 96 / 144 / 192` px。

## 替换方法

先备份现有图标：

```bash
cd E:/code/agent_stu/self/Whetstone
cp -r android/app/src/main/res/mipmap-* backup/mipmap-before-icon-change/
```

选中某款后覆盖（以 A 为例）：

```bash
cp design/icons/concept-a/mipmap-mdpi/ic_launcher.png      android/app/src/main/res/mipmap-mdpi/ic_launcher.png
cp design/icons/concept-a/mipmap-hdpi/ic_launcher.png      android/app/src/main/res/mipmap-hdpi/ic_launcher.png
cp design/icons/concept-a/mipmap-xhdpi/ic_launcher.png     android/app/src/main/res/mipmap-xhdpi/ic_launcher.png
cp design/icons/concept-a/mipmap-xxhdpi/ic_launcher.png    android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png
cp design/icons/concept-a/mipmap-xxxhdpi/ic_launcher.png   android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png
```

再出包（保持已验证的 arm64 参数，避免退回 49MB 全 ABI 包）：

```bash
flutter build apk --release --target-platform android-arm64
```

## 关于自适应图标

本项目目前只有传统 `mipmap-*/ic_launcher.png`，Android 8+ 会由系统套用圆形/圆角方形 mask。三款主体都收在安全区内，直接替换即可正常显示。

若后续要做完整的自适应图标（前景层 + 背景层 + 单色层），可基于同名 SVG 拆分导出，不必重画。
