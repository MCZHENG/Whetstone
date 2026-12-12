# 从零开始学 Flutter

## 以「砺石」训练 APP 为实战案例

> **关于本教程**
>
> - 这是一份给**零基础**读者的 Flutter 入门教程。不需要事先学过 Dart，也不需要学过移动端开发。
> - 教程里出现的每一段代码，都来自真实项目 `E:/code/agent_stu/self/Whetstone`（Flutter 训练 APP「砺石」），不是凭空编的教学玩具。代码上方的路径就是它在仓库里的位置。
> - 教程用**标准 Markdown** 写成，不依赖插件：没有 Mermaid 图、没有 HTML、没有脚注，用任何 Markdown 阅读器打开都能正常看。
> - 标记约定：`📌` 必须记住的概念；`🛠` 动手练习；`⚠️` 真实踩过的坑；`💡` 生活类比。
> - 读法：第 0～7 章是基础，第 8～10 章是项目实战拆解，第 11～12 章是测试与打包，第 13 章告诉你怎么继续。每章末尾都有练习，**建议边读边敲**。

---

## 目录

- [第 0 章 先看清我们要造什么东西](#第-0-章-先看清我们要造什么东西)
- [第 1 章 环境搭建：让第一行代码跑起来](#第-1-章-环境搭建让第一行代码跑起来)
- [第 2 章 Dart 速成：只学够用的](#第-2-章-dart-速成只学够用的)
- [第 3 章 第一个页面：Widget 是乐高积木](#第-3-章-第一个页面widget-是乐高积木)
- [第 4 章 布局：把积木摆整齐](#第-4-章-布局把积木摆整齐)
- [第 5 章 状态：让界面动起来](#第-5-章-状态让界面动起来)
- [第 6 章 路由与数据：从首页走到训练页](#第-6-章-路由与数据从首页走到训练页)
- [第 7 章 复用：把重复代码收进组件](#第-7-章-复用把重复代码收进组件)
- [第 8 章 完整训练页拆解：文字舒尔特](#第-8-章-完整训练页拆解文字舒尔特)
- [第 9 章 存数据：本地持久化](#第-9-章-存数据本地持久化)
- [第 10 章 自定义绘制：让光点动起来（进阶）](#第-10-章-自定义绘制让光点动起来进阶)
- [第 11 章 测试：别让改动悄悄弄坏东西](#第-11-章-测试别让改动悄悄弄坏东西)
- [第 12 章 打包发布](#第-12-章-打包发布)
- [第 13 章 如何继续：把自己的想法做成训练](#第-13-章-如何继续把自己的想法做成训练)
- [附录 A 命令速查](#附录-a-命令速查)
- [附录 B 项目文件地图](#附录-b-项目文件地图)
- [附录 C 术语表](#附录-c-术语表)
- [附录 D 练习提示](#附录-d-练习提示)

---

## 第 0 章 先看清我们要造什么东西

### 0.1 「砺石」是什么

「砺石」是一个提升训练类 APP：6 个训练类别、34 项练习，覆盖速读、专注力、瞬时记忆、记忆力、动态视力、脑力与手脑协调。它完全离线运行，训练数据只存本机。

用户看到的界面其实是**三层导航**：

```
首页（6 张类别卡）
  │  点「速读训练」
  ▼
类别页（12 张练习卡）
  │  点「文字舒尔特」
  ▼
训练页（出题 → 计时 → 点字 → 判分）
  │  完成
  ▼
结果层（本次成绩 / 历史最佳 / 较上次 / 下一步 / 再来一次）
```

📌 **记住这个结构**。后面所有 Flutter 概念——路由、数据、状态、组件——都是为这四层服务的。学一个技术点时，先问自己："它在哪一层用？"

### 0.2 把 APP 翻译成技术清单

| 用户看到的东西 | 背后的技术 | 项目里的文件 |
|---|---|---|
| 一个图标、一行文字 | Widget（组件） | 所有 `lib/pages/**/*.dart` |
| 紫色主题、深色模式 | ThemeData + 静态配置 + 持久化 | `lib/theme/app_theme.dart` |
| 手机 / 平板不同排版 | MediaQuery + 响应式工具 | `lib/theme/responsive.dart` |
| 首页卡片的内容 | 数据模型 + 常量列表 | `lib/models/exercise.dart`、`lib/data/exercises.dart` |
| 从首页跳到训练页 | 命名路由 Navigator | `lib/app.dart`、`lib/data/exercises.dart`（`AppRoutes`） |
| 倒计时、光点移动 | StatefulWidget + Timer / AnimationController | 各训练页，如 `lib/pages/brain/reaction_page.dart` |
| 光点沿曲线跑 | CustomPaint / CustomPainter | `lib/pages/speed/eye_tracking_page.dart` |
| 答题按钮对绿错红 | 公共组件 + 语义色 | `lib/widgets/common.dart` |
| 成绩、最佳、累计次数 | shared_preferences 本地存储 | `lib/storage/result_store.dart` |
| 升级降档 | 自适应规则 | `lib/services/adaptive_service.dart` |
| 验证没写坏 | 单元测试 / widget 测试 | `test/*.dart` |
| 装机包 | Gradle 打包 | `android/app/build.gradle.kts` |

这张表就是整份教程的地图。**Flutter 开发的核心工作，就是"把数据变成 Widget，把用户操作变回数据"**，其余都是围绕这件事的辅助。

### 0.3 项目目录长什么样

```
Whetstone/
├── lib/                              # 所有 Dart 源码都在这里
│   ├── main.dart                     # 程序入口：初始化 + runApp
│   ├── app.dart                      # MaterialApp + 31 个路由
│   ├── theme/
│   │   ├── app_theme.dart            # 配色、深浅主题、主题持久化
│   │   └── responsive.dart           # 手机/平板适配工具
│   ├── models/exercise.dart          # Exercise / TrainingCategory 数据模型
│   ├── data/
│   │   ├── exercises.dart            # 路由常量 + 6 类 34 项练习数据
│   │   └── passages.dart             # 100 篇速读短文 + 400 道题
│   ├── storage/result_store.dart     # 成绩本地持久化
│   ├── services/
│   │   ├── adaptive_service.dart     # 统一升降档规则
│   │   └── daily_plan_service.dart   # 每日 3 项
│   ├── widgets/common.dart           # 结果弹层、档位选择器等公共组件
│   └── pages/                        # 各训练页，按类别分目录
│       ├── home_page.dart
│       ├── category_page.dart
│       ├── speed/ focus/ memory/ vision/ brain/
├── test/                             # 测试文件
├── android/                          # Android 原生工程与打包配置
├── ios/                              # iOS 原生工程
├── pubspec.yaml                      # 项目配置与依赖
└── README.md
```

💡 **类比**：`lib/` 像餐厅的厨房，`pages/` 是一道道菜，`widgets/` 是通用餐具，`data/` 是食材清单，`services/` 是厨房规则，`test/` 是试菜员，`android/` 和 `ios/` 是外卖包装。

---

## 第 1 章 环境搭建：让第一行代码跑起来

### 1.1 需要准备三样东西

| 东西 | 作用 | 本项目的情况 |
|---|---|---|
| Flutter SDK | 编译器 + 框架 + 工具链 | 作者本机装在 `D:\software\flutter`，版本 3.50.1（请按自己的安装路径替换） |
| 代码编辑器 | 写代码、看报错 | VS Code（装 Flutter/Dart 插件）或 Android Studio |
| 运行设备 | 看效果 | 安卓真机、安卓模拟器，或 Windows 桌面（调试用） |

📌 **新手最容易卡在第一步**：Flutter 命令找不到。把 Flutter SDK 的 `bin` 目录（作者本机为 `D:\software\flutter\bin`）加到系统 PATH，或者干脆全程用绝对路径调用：

```bash
"D:/software/flutter/bin/flutter.bat" --version
```

### 1.2 国内网络：先配镜像

Flutter 的工具链和 Dart 包默认从国外服务器下载，国内经常卡住。国内镜像是必配项：

```bash
PUB_HOSTED_URL=https://pub.flutter-io.cn
FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn
```

在 Windows 上，用「系统属性 → 环境变量」添加这两条，或者临时在 Git Bash 里 `export`。

⚠️ **真实踩坑 1：Gradle 下载假死。** 本项目早期构建卡了近一小时，根因是 Android Gradle 插件仓库连不上。解决办法是在项目级 `settings.gradle.kts` 前置阿里云镜像。这是 Android 原生构建层的问题，和 Dart 代码无关——记住这个区分，以后排错会快很多。

⚠️ **真实踩坑 2：代理拦截测试。** `flutter test` 时 `flutter_tester` 通过 localhost websocket 和工具链通信，系统代理会把这个连接拦掉，表现为测试莫名挂起。本项目验证时的固定写法：

```bash
env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy \
  NO_PROXY="localhost,127.0.0.1" \
  "D:/software/flutter/bin/flutter.bat" test --concurrency=1
```

（Windows PowerShell 没有 `env -u`，可以在 shell 里先 `unset` 代理变量，或在系统代理设置里给 `localhost,127.0.0.1` 加白名单。）

### 1.3 创建你的第一个项目

```bash
flutter create whetstone
cd whetstone
flutter pub get      # 下载 pubspec.yaml 里声明的依赖
flutter run          # 编译并运行到连接的设备
```

`flutter create` 会生成一堆原生目录。**你 95% 的时间只会待在 `lib/` 里**，其他目录先当它们是"包装盒"。

### 1.4 三条命令走天下

```bash
flutter analyze                 # 静态检查：找语法错误、未用变量、潜在问题
flutter test --concurrency=1    # 跑测试
flutter build apk --release     # 打 Android 安装包
```

📌 养成习惯：**每次改完代码先 `analyze`，再 `test`，最后才 `build`**。本项目现在的合格线是 analyze 0 error / 0 warning、test 全过、build 成功。

### 1.5 逐行读 `pubspec.yaml`

这是项目的"身份证"：

```yaml
name: whetstone
description: 砺石 —— 个人能力提升训练 APP，从速读训练开始。
publish_to: "none"
version: 0.1.0+1

environment:
  sdk: ">=3.0.0 <4.0.0"

dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.6
  shared_preferences: ^2.2.3

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.0.0

flutter:
  uses-material-design: true
```

| 字段 | 含义 |
|---|---|
| `name` | 包名。Dart 里 `import 'package:whetstone/app.dart'` 用的就是它 |
| `version: 0.1.0+1` | 前半是版本名（给人看），`+1` 是版本号（给应用商店看） |
| `environment.sdk` | Dart SDK 版本范围 |
| `dependencies` | 运行时依赖。本项目只用了 `shared_preferences` 这一个第三方库 |
| `dev_dependencies` | 开发期依赖（测试、代码检查），不进安装包 |
| `^1.0.6` | 插入符号：允许 1.x.x 中不低于 1.0.6 的版本，不会跳到 2.0 |

💡 这个 APP 一个第三方状态管理库（如 Provider / Riverpod）都没用，全靠 Flutter 自带能力。这对新手是好事：**先把原生的 `setState` 用明白，再谈框架。**

### 1.6 新建项目后必做的三件事

1. 把 `lib/main.dart` 自带的计数器示例删掉，换成本教程第 3 章的代码。
2. 在 `pubspec.yaml` 里改 `name` 和 `description`。
3. 跑一次 `flutter analyze`，确认干净。

⚠️ **真实踩坑 3：`flutter test` 并发模式漏加载新测试文件。** 本项目加完 `test/passages_test.dart` 后，默认 `flutter test` 只跑出 21 项，明确指定文件跑才是 27 项。最终发现必须加 `--concurrency=1` 才稳定跑全。所以本项目的测试命令永远带这个参数——**工具的行为不完全可信，关键验证要多看一眼输出**。

🛠 **练习 1-1**：创建项目 `hello_whetstone`，改 `description` 为你的 APP 名，运行到设备上，看到默认计数器页面就算过关。

---

## 第 2 章 Dart 速成：只学够用的

Dart 是 Flutter 用的语言。你不需要先系统学完一整本书——下面这些概念，已经覆盖本项目 95% 的代码。

### 2.1 变量：`var` / `final` / `const`

```dart
var name = '砺石';                 // 类型自动推断，之后还能改
final String title = '能力训练';    // 运行时赋值一次，之后不能改
const int maxLevel = 6;            // 编译期常量，从写下的那一刻就定了
```

💡 **类比**：`var` 是便利贴（随时重写），`final` 是刻在石头上的字（刻的时候才知道内容），`const` 是印刷体（印刷厂里就定死了）。

📌 **Flutter 里的铁律**：Widget 的构造参数、颜色、尺寸这些不变的东西，尽量用 `const`。编译器能复用它们，滚动列表会明显更顺。项目里 `AppTheme` 大量使用 `const Color(0xFF4F46E5)` 就是这个原因。

> `0xFF4F46E5` 是 8 位 ARGB 颜色：`FF` 是不透明度，`4F46E5` 是 RGB 十六进制。写全 8 位可以避免 `withOpacity` 在不同版本的行为差异——这是项目注释里明确写的约定。

### 2.2 函数与箭头函数

```dart
// 完整写法
double add(double a, double b) {
  return a + b;
}

// 只有一行 return 时，可以简写
double add(double a, double b) => a + b;
```

项目里随处可见这种简写：

```dart
// lib/theme/responsive.dart
static bool isTablet(BuildContext context) {
  return MediaQuery.sizeOf(context).shortestSide >= 600;
}
// 也可以写成 => MediaQuery.sizeOf(context).shortestSide >= 600
```

### 2.3 异步：`Future` / `async` / `await`

这是新手第一道坎，但概念很简单。

```dart
// lib/theme/app_theme.dart
static Future<void> loadThemeMode() async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  darkMode = prefs.getBool(_prefKey) ?? false;
  darkNotifier.value = darkMode;
}
```

💡 **类比：点外卖。** 你下单（`SharedPreferences.getInstance()`）后不会一直站在门口等，而是去做别的事；骑手到了（Future 完成），你才开门拿餐（`await` 后面的代码继续执行）。

- `Future<T>` 表示"未来会给出一个 T 类型的值"。
- `async` 把函数标记为异步。
- `await` 在这里"暂停"函数，但不卡住整个 APP。
- 调用 `await` 的地方，函数自己也要写成 `async`。

📌 **对应到 Flutter**：读写本地存储、网络请求都是异步的。而 UI 构建（`build` 方法）是同步的——不能在 `build` 里 `await`，只能在 `initState` 或按钮回调里异步取数据，然后 `setState` 刷新。

### 2.4 类、构造函数、getter

看项目里的真实模型：

```dart
// lib/models/exercise.dart（节选）
enum ScoreDirection { higherIsBetter, lowerIsBetter }

class Exercise {
  const Exercise({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.color,
    required this.route,
    required this.scoreUnit,
    required this.scoreDirection,
  });

  final String id;
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color color;
  final String route;
  final String scoreUnit;
  final ScoreDirection scoreDirection;

  String formatScore(double value) {
    switch (id) {
      case 'reaction':
      case 'alternation':
        return '${value.round()} ms';
      case 'schulte':
      case 'visual_search':
        return '${value.toStringAsFixed(1)} s';
      default:
        return '${value.round()} $scoreUnit';
    }
  }
}
```

要点：

- `class Exercise` 是"练习题的档案卡"模板。
- `const Exercise(...)` 是构造函数；`required this.id` 表示创建对象时**必须**给 `id` 赋值。
- `final` 字段只能在构造时赋值一次——档案卡发出来就不能改。
- `formatScore()` 是方法：统一成绩文案口径，避免各页面各写一套。

**getter** 是不带括号的"属性"，项目里用得很多：

```dart
// lib/theme/app_theme.dart
static Color get background =>
    darkMode ? const Color(0xFF15171E) : const Color(0xFFF6F7FB);
```

调用时写 `AppTheme.background`，**不加括号**，但每次调用都会重新计算（所以主题切换后能立刻拿到新颜色）。

### 2.5 枚举 `enum`

```dart
enum ScoreDirection { higherIsBetter, lowerIsBetter }
```

枚举就是"有限的几个选项"。反应时越短越好，答题数越多越好——用枚举表达比用布尔值 `bool` 清楚得多。

训练页里也用枚举管理阶段：

```dart
// lib/pages/brain/reaction_page.dart
enum _Phase { ready, waiting, go, falseStart, finished }
```

💡 下划线开头的名字在 Dart 里表示**私有**，只在当前文件可见。

### 2.6 集合与泛型

```dart
List<String> _sentences = <String>['眼睛跟住引导点不要回跳', ...];
Map<String, double?> _best = <String, double?>{};
```

- `List<String>`：字符串列表，像一排格子。
- `Map<String, double?>`：键是字符串（练习 id），值是可空的 double（最佳成绩）。
- 泛型 `<...>` 是"里面装什么类型"的标签，让编译器帮你挡住错误类型。

项目里 `category_page.dart` 用 `Future.wait` 并发读取多项最佳成绩：

```dart
final List<double?> bests = await Future.wait<double?>(
  exercises.map<Future<double?>>(
    (Exercise exercise) => ResultStore.instance.bestOf(exercise.id),
  ),
);
```

📌 `map` 是"转换每个元素"，`Future.wait` 是"等所有异步任务都完成"。写一遍就记住这个组合，很常用。

### 2.7 空安全：`?`、`!`、`late`、`??`

Dart 3 默认空安全：变量不能是 `null`，除非你明确允许。

| 符号 | 读法 | 例子 | 含义 |
|---|---|---|---|
| `Type?` | 可空类型 | `double? best` | 可能是 double，也可能是 null |
| `!` | 强制拆箱 | `findExercise(id)!` | 我保证它不是 null，出错就崩 |
| `late` | 延迟初始化 | `late String _sentence` | 现在不赋值，但我保证用之前会赋 |
| `??` | 空则取 | `prefs.getBool(k) ?? false` | 左边是 null 就用右边 |
| `?.` | 空则跳过 | `ModalRoute.of(context)?.settings` | 左边是 null 就整个表达式返回 null |

⚠️ `!` 是"我保证"，不是"它一定"。项目里 `findExercise('text_schulte')!` 之所以安全，是因为这个 id 在数据层确实存在。随便对可能为 null 的东西用 `!`，会收获一个红屏崩溃。

### 2.8 级联运算符 `..`

```dart
final Paint p = Paint()
  ..color = AppTheme.divider
  ..style = PaintingStyle.stroke
  ..strokeWidth = 1.8;
```

💡 **类比**：`..` 是"同一支笔连续做几个动作"——不用每次都把笔重新拿起来。它返回的是**原对象本身**，所以可以一路点下去。

### 2.9 字符串插值

```dart
'${value.round()} ms'
'累计训练 $_totalSessions 次'
'距升级还差 ${promoteAfter - goodStreak} 次'
```

`${表达式}` 里可以写任意 Dart 表达式；只是单个变量名时，`$` 后面的花括号可以省略。

🛠 **练习 2-1**：仿照 `Exercise.formatScore`，写一个函数 `formatReaction(int ms)`：小于 1000 时返回 `"850 ms"`，否则返回 `"1.2 s"`。（提示：`ms / 1000` 是 double，`toStringAsFixed(1)` 保留一位小数。）

---

## 第 3 章 第一个页面：Widget 是乐高积木

### 3.1 一切皆 Widget

Flutter 的界面由 Widget 拼成。文字是 `Text`，图片是 `Image`，按钮是 `ElevatedButton`，一列布局是 `Column`。

💡 **类比：Widget 是建筑图纸，不是房子本身。** 图纸写"这里放一扇窗"，但图纸可以撕掉重画无数张。Flutter 也经常重新画图纸（`build` 方法会被反复调用），真正耗时的"盖房子"（渲染到屏幕）由引擎优化过，只更新变化的部分。

📌 **最重要的两条心智模型：**

1. **Widget 不可变**。想改界面，不是修改旧 Widget，而是创建新的 Widget 描述。
2. **UI = f(State)**。界面长什么样，是当前状态的函数。状态变了，调用 `setState`，界面重建。

### 3.2 两种 Widget

| 类型 | 什么时候用 | 项目例子 |
|---|---|---|
| `StatelessWidget` | 展示内容不随用户操作改变 | `TrainingIntro`、`ScoreBadge`、`Countdown` |
| `StatefulWidget` | 有计时、选中项、答题进度等会变的东西 | 所有训练页、`HomePage`、`CategoryPage` |

`StatelessWidget` 长这样：

```dart
class ScoreBadge extends StatelessWidget {
  ScoreBadge({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(/* ... */);
  }
}
```

`StatefulWidget` 有两个类：Widget 本身（不可变）和它的 `State`（可变）：

```dart
// lib/pages/brain/reaction_page.dart
class ReactionPage extends StatefulWidget {
  ReactionPage({super.key});

  @override
  State<ReactionPage> createState() => _ReactionPageState();
}

class _ReactionPageState extends State<ReactionPage> {
  int _lastMs = 0;
  // 所有会变的字段都放在 State 里

  @override
  Widget build(BuildContext context) { /* ... */ }
}
```

📌 想访问 State 里的字段（如 `widget.categoryId`），在 State 类里用 `widget.xxx`。

### 3.3 应用的骨架：从 `main()` 到 `MaterialApp`

```dart
// lib/main.dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppTheme.loadThemeMode();       // 启动时先恢复主题
  runApp(WhetstoneApp());
  /* 设置屏幕方向…… */
  runApp(WhetstoneApp());                // ← 这里又调用了一次
}
```

⚠️ **这里有个真实的小瑕疵**：`runApp` 被调用了两次。Flutter 允许后一次覆盖前一次，所以 APP 能正常跑，但属于冗余。正确做法是**先把所有初始化（主题、方向、存储）做完，最后只调用一次 `runApp`**。看到真实项目里也有不完美的地方很正常——重点是你能识别出来。

```dart
// lib/app.dart（节选）
class WhetstoneApp extends StatefulWidget {
  const WhetstoneApp({super.key});

  @override
  State<WhetstoneApp> createState() => _WhetstoneAppState();
}

class _WhetstoneAppState extends State<WhetstoneApp> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '砺石 · 能力训练',
      debugShowCheckedModeBanner: false,   // 去掉右上角 DEBUG 标签
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: AppTheme.darkMode ? ThemeMode.dark : ThemeMode.light,
      initialRoute: AppRoutes.home,
      routes: <String, WidgetBuilder>{
        AppRoutes.home: (BuildContext context) => HomePage(),
        // ……其余 30 个路由
      },
    );
  }
}
```

`MaterialApp` 是整棵 Widget 树的根，负责主题、路由、导航。你自己的页面都挂在它下面。

### 3.4 `Scaffold`：一页楼的标准骨架

```dart
// lib/pages/category_page.dart（节选）
Scaffold(
  appBar: AppBar(title: Text(_category.title)),
  body: SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(/* ... */),
      child: Responsive.wrap(
        context,
        child: Column(/* ... */),
      ),
    ),
  ),
)
```

`Scaffold` 提供 appBar、body、底部导航、浮动按钮等"一页应用"的标准结构。项目里 `Scaffold` 的固定搭配是：

```
Scaffold
└── SafeArea              # 避开状态栏、刘海、手势条
    └── SingleChildScrollView   # 内容可能超过一屏，允许滚动
        └── Responsive.wrap     # 平板上限宽居中
            └── Column          # 真正的内容
```

📌 记住这个套娃顺序，项目里几乎所有页面都是这个结构。

### 3.5 写一个最小可运行页面

把 `lib/main.dart` 改成下面这样，就能看到你的第一个页面：

```dart
import 'package:flutter/material.dart';

void main() => runApp(const MyFirstApp());

class MyFirstApp extends StatelessWidget {
  const MyFirstApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('砺石 · 第一页')),
        body: const Center(
          child: Text('每一次练习，都在打磨更好的自己。'),
        ),
      ),
    );
  }
}
```

🛠 **练习 3-1**：在上例里加一个 `ElevatedButton`，点击后在控制台打印 `print('开始训练')`。提示：按钮的 `onPressed` 参数接受一个函数。

---

## 第 4 章 布局：把积木摆整齐

### 4.1 主轴与交叉轴

`Row` 横向排，`Column` 纵向排。它们都有"主轴"（排列方向）和"交叉轴"（垂直方向）：

```
Row（主轴 → 横向）
┌─────────────────────────────┐
│  [A]   [B]   [C]            │   交叉轴 ↓ 纵向
└─────────────────────────────┘

Column（主轴 ↓ 纵向）
┌─────────────────────────────┐
│  [A]                        │
│  [B]       主轴 ↓           │   交叉轴 → 横向
│  [C]                        │
└─────────────────────────────┘
```

`mainAxisAlignment` 控制主轴对齐，`crossAxisAlignment` 控制交叉轴对齐。

### 4.2 占位三件套

| Widget | 作用 | 项目里的用法 |
|---|---|---|
| `SizedBox(height: 16)` | 固定空白间隔（比 `Container` 轻） | `home_page.dart` 里到处都是 |
| `Expanded` | 吃掉剩余空间 | 卡片底部把按钮推到右边 |
| `Spacer()` | `Expanded` 的简写版，只占位 | `home_page.dart:95` 把「成长统计」推到右边 |

⚠️ **经典报错**：`RenderFlex children have non-zero flex but incoming width constraints are unbounded.` 意思是"在可以无限宽的地方用了 Expanded"。常见场景：把 `Expanded` 放进 `SingleChildScrollView` 的纵向 Column 里。解决：给容器一个确定高度，或去掉 `Expanded`。

### 4.3 `Container`：盒子 + 装修

```dart
// lib/pages/category_page.dart 中的练习卡片（节选）
Container(
  padding: EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: AppTheme.surface,
    borderRadius: BorderRadius.circular(AppTheme.radius),
    boxShadow: <BoxShadow>[
      BoxShadow(
        color: Color(0x0A1F2430),
        blurRadius: 14,
        offset: Offset(0, 5),
      ),
    ],
  ),
  child: Column(/* ... */),
)
```

`Container` 相当于"盒子 + padding + 边框 + 阴影 + 背景"打包。`BoxDecoration` 负责装修。

💡 类比：`Container` 是快递盒，`padding` 是里面的泡沫，`decoration` 是包装纸，`child` 是里面的东西。

### 4.4 网格：`GridView.count`

首页 6 张类别卡和类别页的练习卡都用网格：

```dart
// lib/pages/home_page.dart:115
GridView.count(
  crossAxisCount: Responsive.gridColumns(context),  // 手机2列/平板3列/横屏4列
  shrinkWrap: true,                                  // 高度由内容决定
  physics: NeverScrollableScrollPhysics(),           // 自己不滚，交给外层
  mainAxisSpacing: 14,
  crossAxisSpacing: 14,
  childAspectRatio: 1.02,                            // 宽高比≈1，接近方卡
  children: trainingCategories.map<Widget>(_buildCategoryCard).toList(),
)
```

📌 `shrinkWrap: true` + `NeverScrollableScrollPhysics()` 是一对固定组合：**让网格嵌在外层 `SingleChildScrollView` 里，不产生双重滚动**。

### 4.5 响应式：一套代码适配手机和平板

```dart
// lib/theme/responsive.dart
class Responsive {
  const Responsive._();

  static bool isTablet(BuildContext context) {
    return MediaQuery.sizeOf(context).shortestSide >= 600;
  }

  static int gridColumns(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    if (width >= 1000) return 4;
    if (width >= 600) return 3;
    return 2;
  }

  static double horizontalPadding(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    if (width >= 1000) return (width - 960) / 2;
    if (width >= 600) return (width - 720) / 2;
    return 20.0;
  }
}
```

| 屏幕 | 逻辑宽度 | 列数 | 左右边距 |
|---|---|---|---|
| 手机竖屏 | 360–430dp | 2 | 20dp |
| 12.6 寸平板竖屏 | ~800dp | 3 | (800−720)/2 = 40dp |
| 12.6 寸平板横屏 | ~1280dp | 4 | (1280−960)/2 = 160dp |

📌 **dp（逻辑像素）不是物理像素**。同一个 dp 在不同屏幕上看起来大小相近，所以布局一律用 dp，不要写死物理像素。

`main.dart` 里还根据最短边决定屏幕方向：手机锁竖屏（避免点击目标错位），平板允许横竖屏。

### 4.6 `LayoutBuilder`：拿到父级给的实际尺寸

有些布局必须知道"我实际有多宽"才能决定怎么摆。项目里的档位选择器就是例子：

```dart
// lib/widgets/common.dart:133
@override
Widget build(BuildContext context) {
  return LayoutBuilder(
    builder: (BuildContext context, BoxConstraints constraints) {
      final double avail = constraints.maxWidth - 8;
      final double each = labels.isEmpty ? avail : avail / labels.length;
      // 用 TextPainter 测量文字实际宽度
      double maxLabel = 0;
      for (final String l in labels) {
        final double w = _labelWidth(context, l);
        if (w > maxLabel) maxLabel = w;
      }
      final bool needWrap = labels.length > 3 && maxLabel + 10 > each;
      return Container(
        // 放不下就折行，放得下就单行等分
        child: needWrap ? _buildGrid(avail) : _buildRow(),
      );
    },
  );
}
```

💡 类比：`LayoutBuilder` 像裁缝先量尺寸再决定怎么裁剪，而不是凭想象做衣服。

🛠 **练习 4-1**：仿照 `_buildCategoryCard`，写一个 `SizedBox(width: 120, height: 120)` 的卡片，里面放图标 + 标题 + "N 项练习"，然后用 `GridView.count` 摆 6 个。

---

## 第 5 章 状态：让界面动起来

### 5.1 `setState` 是什么

调用 `setState(() { ... })` 做两件事：

1. 执行闭包里对状态的修改；
2. 标记这个 State 需要重建，Flutter 会重新调用 `build`。

```dart
// lib/pages/speed/text_schulte_page.dart:447
void _onCellTap(String word) {
  if (_finished) return;
  if (!_running) _start();
  if (word == _target[_next]) {
    setState(() => _next++);                 // 进度 +1 → 重建界面
    if (_next >= _target.length) _complete();
  } else {
    setState(() => _mistakes++);             // 错误数 +1 → 显示提示
  }
}
```

📌 **不要在 `setState` 里做耗时操作**（读写文件、网络请求）。只改变量，然后让 `build` 去画。

### 5.2 生命周期：`initState` 与 `dispose`

```dart
@override
void initState() {
  super.initState();
  _loadAdaptive();       // 页面创建时读档位
}

@override
void dispose() {
  _ticker?.cancel();     // 页面销毁时取消定时器
  super.dispose();
}
```

📌 **凡是开了定时器、动画控制器、监听器，都必须在 `dispose` 里关掉**。否则页面退出后它还在后台跑，轻则耗电，重则崩溃。

`app.dart` 里主题监听器也是一对：

```dart
AppTheme.darkNotifier.addListener(_onThemeChanged);   // initState
AppTheme.darkNotifier.removeListener(_onThemeChanged); // dispose
```

### 5.3 `mounted`：异步回来时页面可能已经没了

项目里到处都是这句：

```dart
Future<void> _loadPlan() async {
  final DailyPlan plan = await DailyPlanService.load();
  if (!mounted) return;      // ← 页面已销毁，别再 setState
  setState(() => _plan = plan);
}
```

💡 类比：你点了外卖，但搬家了。骑手到了发现房子已经不是你的，就别硬往里塞了。

📌 **规则**：任何 `await` 之后如果要 `setState` 或用 `context`，先检查 `if (!mounted) return;`。

### 5.4 计时三兄弟

| 工具 | 用途 | 项目例子 |
|---|---|---|
| `Timer(duration, callback)` | 一次性延迟 | 反应时的"随机等待后变绿" |
| `Timer.periodic(d, cb)` | 周期性刷新 | 文字舒尔特每 50ms 更新已用时 |
| `Stopwatch` | 精确计时 | 所有计时类训练的成绩 |

```dart
// lib/pages/brain/reaction_page.dart:39
void _startRound() {
  _timer?.cancel();
  setState(() => _phase = _Phase.waiting);

  // 随机等待，避免用户靠节奏预判
  final Duration delay = Duration(milliseconds: 1000 + _random.nextInt(2500));
  _timer = Timer(delay, () {
    if (!mounted) return;
    _stopwatch = Stopwatch()..start();
    setState(() => _phase = _Phase.go);
  });
}
```

```dart
// lib/pages/speed/text_schulte_page.dart:437
void _start() {
  _stopwatch = Stopwatch()..start();
  _running = true;
  _ticker = Timer.periodic(const Duration(milliseconds: 50), (Timer timer) {
    if (!mounted) return;
    setState(() => _elapsed = _stopwatch!.elapsed);
  });
  setState(() {});
}
```

### 5.5 状态机：一次反应时训练的全流程

```
       点击
   ┌──────────→ ready ──────────┐
   │              │             │ 满5轮
   │              │ 点击        ▼
   │              ▼          finished ──→ 提交成绩
   │           waiting
   │              │ 随机 1~3.5 秒
   │        ┌─────┴─────┐
   │ 抢跑   │           │ 到时
   │  ▼     │           ▼
   └── falseStart    go ←────┐
                   │         │
                   │ 点击    │ 未够5轮
                   ▼         │
                ready ───────┘
```

对应的代码就是 `switch (_phase)`：

```dart
void _handleTap() {
  HapticFeedback.lightImpact();
  switch (_phase) {
    case _Phase.ready:
      _startRound();
      break;
    case _Phase.waiting:
      _timer?.cancel();
      setState(() { _falseStarts++; _phase = _Phase.falseStart; });
      break;
    case _Phase.go:
      _stopwatch?.stop();
      final int ms = _stopwatch?.elapsedMilliseconds ?? 0;
      _records.add(ms);
      setState(() { _lastMs = ms; _phase = _Phase.ready; });
      if (_records.length >= totalRounds) _finish();
      break;
    case _Phase.falseStart:
      _startRound();
      break;
    case _Phase.finished:
      break;
  }
}
```

📌 **状态机是写交互的利器**：把"现在处于什么阶段"和"这个阶段收到点击该做什么"列清楚，代码就自然出来了。比一堆 `if/else` 布尔变量清晰得多。

### 5.6 ⚠️ 一个真实 BUG：动画回到起点会"重入"

眼动追踪页曾出现"画圈只跑一圈就弹结果"。根因是：在 `AnimationController` 已经 `completed` 时调用 `forward(from: 0)`，会同步触发 `dismissed` 状态回调，导致结算逻辑重入两次。

解决办法是加一个 `_suppressStatus` 抑制标志，在主动重置期间忽略状态回调；同时把 `_start` 的顺序固定为"抑制 → stop → reset → 置状态 → forward"。

💡 **教训**：动画控制器的状态回调不等于"这一轮真的播完了"，它也可能是在被你手动重置。区分"用户完成的"和"程序触发的"，是动画类训练的常见课题。

🛠 **练习 5-1**：写一个 3 秒倒计时页面：点击开始后用 `Timer.periodic` 每秒减 1，最后 3 秒文字变红，到 0 自动停。别忘了在 `dispose` 里取消 Timer。

---

## 第 6 章 路由与数据：从首页走到训练页

### 6.1 命名路由

Flutter 里跳页有两种方式：`Navigator.push(context, MaterialPageRoute(...))` 和命名路由。项目选后者，因为页面多（31 个路由），字符串集中管理更不容易拼错。

```dart
// lib/data/exercises.dart（节选）
class AppRoutes {
  static const String home = '/';
  static const String category = '/category';
  static const String stats = '/stats';
  static const String eyeTracking = '/speed/eye-tracking';
  static const String textSchulte = '/speed/text-schulte';
  static const String reaction = '/brain/reaction';
  // ……其余 25 个
}
```

### 6.2 注册与跳转

```dart
// lib/app.dart
MaterialApp(
  initialRoute: AppRoutes.home,
  routes: <String, WidgetBuilder>{
    AppRoutes.home: (BuildContext context) => HomePage(),
    AppRoutes.category: (BuildContext context) {
      final Object? args = ModalRoute.of(context)?.settings.arguments;
      final String categoryId = args is String ? args : 'speed';
      return CategoryPage(categoryId: categoryId);
    },
    AppRoutes.textSchulte: (BuildContext context) => TextSchultePage(),
    // ……
  },
)
```

```dart
// lib/pages/home_page.dart:45
Future<void> _openCategory(TrainingCategory category) async {
  if (!category.available) return;
  await Navigator.of(context).pushNamed(
    AppRoutes.category,
    arguments: category.id,        // ← 传参
  );
  if (!mounted) return;
  await _loadTotal();              // ← 返回后刷新成绩
  await _loadPlan();               // ← 刷新每日计划
}
```

📌 **`pushNamed` 是 `await` 的**：等用户从下一页返回，这里才继续。所以"返回后刷新数据"直接写在 `await` 后面即可。

### 6.3 数据驱动 UI

训练项不是写死在页面里的，而是数据：

```dart
// lib/data/exercises.dart（节选）
final List<TrainingCategory> trainingCategories = <TrainingCategory>[
  TrainingCategory(
    id: 'speed',
    title: '速读训练',
    subtitle: '眼动 / 视幅 / 成块 / 不回读 · 每日 10 分钟',
    icon: Icons.speed_rounded,
    color: AppTheme.primary,
    exercises: <Exercise>[
      Exercise(
        id: 'eye_tracking',
        title: '眼动追踪',
        subtitle: '盯住引导点，眼睛不回跳',
        description: '红点是节奏器……',
        icon: Icons.remove_red_eye_rounded,
        color: AppTheme.eye,
        route: AppRoutes.eyeTracking,
        scoreUnit: '档',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      // ……
    ],
  ),
];
```

首页只做一件事：把 `trainingCategories` 映射成卡片。

```dart
children: trainingCategories.map<Widget>(_buildCategoryCard).toList(),
```

📌 **这就是 Flutter 的核心套路**：数据 → `map` → Widget 列表。改数据时页面自动变，不用改页面代码。

### 6.4 查找函数

```dart
final Exercise? exercise = findExercise(id);
final TrainingCategory? category = findCategory('speed');
```

这两个函数在 `lib/data/exercises.dart` 里，负责从常量列表里按 id 找对象。返回可空类型，所以调用方要处理"找不到"的情况。

🛠 **练习 6-1**：按下面三步，给 APP 加一项"呼吸计数"训练（只需要空页面即可）：

1. 在 `AppRoutes` 加 `static const String breathCount = '/focus/breath-count';`
2. 在 `lib/data/exercises.dart` 的 `focus` 类别 `exercises` 列表里加一个 `Exercise(...)`，`route` 填 `AppRoutes.breathCount`。
3. 新建 `lib/pages/focus/breath_count_page.dart`，写一个 `Scaffold` 页面；再到 `lib/app.dart` 的 `routes` 里注册。

你会发现：**卡片、最佳成绩徽章、结果弹层都自动复用**，这就是数据驱动的好处。

---

## 第 7 章 复用：把重复代码收进组件

### 7.1 先提取方法，再提取类

项目里的提取路径很典型：

1. **方法级**：`home_page.dart` 里的 `_buildHero()`、`_buildDailyPlan()`、`_buildCategoryCard()`——把一坨 `build` 拆成几个小方法。
2. **组件级**：`widgets/common.dart` 里的 `TrainingIntro`、`ScoreBadge`——被多个页面用到的，抽成独立 Widget 类。

📌 **判断标准**：同一段 UI 出现 2 次，先抽方法；出现 3 次以上或跨页面，抽组件。

### 7.2 用构造参数定制组件

```dart
// lib/widgets/common.dart
class TrainingIntro extends StatelessWidget {
  TrainingIntro({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) { /* ... */ }
}
```

调用方：

```dart
TrainingIntro(
  icon: Icons.text_fields_rounded,
  color: AppTheme.chunk,
  title: '按句子顺序点出格子里的字',
  description: '先看句子，再在下方打散的字格里按顺序逐个点出。',
)
```

💡 类比：组件是"填空模板"——结构固定，内容通过参数填进去。

### 7.3 回调：子组件怎么通知父组件

子组件不直接改父组件的状态，而是通过回调"上报事件"：

```dart
class LevelSelector extends StatelessWidget {
  LevelSelector({
    super.key,
    required this.labels,
    required this.selected,
    required this.color,
    required this.onChanged,       // ← 回调参数
  });

  final ValueChanged<int> onChanged;

  Widget _chip(int index, String label) {
    return GestureDetector(
      onTap: () => onChanged(index),  // ← 点击时上报选中的下标
      // ...
    );
  }
}
```

父页面：

```dart
LevelSelector(
  labels: <String>['3×3', '4×4', '5×5'],
  selected: _size - 3,
  color: AppTheme.chunk,
  onChanged: (int index) => _reset(size: index + 3),  // ← 父组件决定怎么响应
)
```

📌 **数据流方向：父 → 子传数据，子 → 父传事件**。这条规则能让你避开绝大多数状态管理难题。

### 7.4 统一提交：一个函数管住所有训练的结果

`lib/widgets/common.dart` 里的 `submitTrainingResult` 是全项目最重要的工具函数：

```dart
Future<void> submitTrainingResult(
  BuildContext context, {
  required String exerciseId,
  required double score,
  required String title,
  required String scoreText,
  required List<String> details,
  required VoidCallback onRetry,
  double? accuracy,
  int? durationSec,
  double minAccuracy = 0,
}) async { /* ... */ }
```

它一次做了 7 件事：

| 步骤 | 做了什么 |
|---|---|
| 1 | 按 `exerciseId` 找到 `Exercise` 元数据 |
| 2 | 用准确率折算"有效成绩" |
| 3 | 读取历史成绩，用于"较上次"对比 |
| 4 | 写入本地存储（成绩、次数、时长、每日计划） |
| 5 | 判断准确率是否达到门限，决定计不计入最佳 |
| 6 | 从同类练习里挑一个作为"下一步建议" |
| 7 | 弹出结果层（`ResultSheet.show`） |

有效成绩的折算规则值得单独看：

```dart
final double ratio = accuracy.clamp(0.0, 100.0) / 100.0;
effective = exercise.scoreDirection == ScoreDirection.higherIsBetter
    ? score * ratio                    // 计数类：错得多 → 有效值低
    : (ratio > 0 ? score / ratio : score * 10);  // 计时类：错得多 → 等价于用时更长
```

💡 **类比**：考试 not only 看速度也看正确率。做了 100 题答对 90 题，有效分是 90 题；跑完 10 秒但错了 10%，等价于"如果都做对需要 11.1 秒"。

📌 **为什么要统一**：34 项训练，如果每项自己写"算分 → 存 → 弹窗"，口径迟早不一致（有的用原始分、有的用有效分，有的记时长有的不记）。统一到一个函数，规则改一次全 APP 生效。

### 7.5 公共组件清单

| 组件 | 作用 |
|---|---|
| `TrainingIntro` | 训练页顶部说明卡 |
| `LevelSelector` | 档位选择器（长标签自动折行） |
| `ScoreBadge` | 练习卡上的"最佳"徽章 |
| `Countdown` | 倒计时，最后 3 秒变红加粗 |
| `TrainingControls` | 统一的暂停/继续/结束控制条 |
| `AnswerButton` | 答题按钮，对=绿/错=红/中性描边 |
| `SafetyNotice` | 眩晕类训练的安全提示 |
| `ResultSheet` | 结果弹层（成绩/最佳/较上次/下一步/再来一次） |

🛠 **练习 7-1**：写一个 `GreetingCard` 无状态组件，接受 `name` 和 `color` 两个参数，显示"你好，{name}"。在两个不同页面里各用一次。

---

## 第 8 章 完整训练页拆解：文字舒尔特

这一章把前面所有知识点串起来，完整走一遍「文字舒尔特」训练页。`lib/pages/speed/text_schulte_page.dart` 有 704 行，但核心逻辑只有下面这六个函数。

### 8.1 一局训练的生命周期

```
页面创建 initState
      │
      ▼
_loadAdaptive()  读取本地档位
      │
      ▼
_reset()         出题：选句 → 截取 → 干扰字 → 打乱 → 重置状态
      │
      ▼
用户点第一个字 ──→ _start()      启动 Stopwatch + 50ms 刷新
      │
      ▼
_onCellTap()     逐字判对/错，更新 _next / _mistakes
      │
      ▼ (点完最后一个字)
_complete()      停表 → 算准确率 → 自适应升降档 → 提交成绩 → 弹结果层
      │
      ▼
onRetry: () => _reset(size: _size)   再来一次
```

📌 **这六个函数就是绝大多数训练页的模板**。换个训练内容，只需要改 `_reset` 怎么出题、`_onCellTap` 怎么判定，其余骨架通用。

### 8.2 出题：洗牌袋 + 随机片段

项目有 304 句语料。如果每局随机抽，很容易连续几局抽到同一句。项目用"洗牌袋"解决：

```dart
final List<String> _bag = <String>[];

String _nextSentence() {
  if (_bag.isEmpty) {
    _bag.addAll(_sentences);
    _bag.shuffle(_random);
  }
  return _bag.removeLast();
}
```

💡 **类比：扑克牌洗牌。** 整副牌洗一次，一张张发完才重新洗。这样 304 句全部出现过之前，绝不会重复。

接着按档位截取连续片段，并从语料池里挑干扰字补足格子：

```dart
void _reset({int? size}) {
  _ticker?.cancel();                       // 先停掉上一局的计时器
  if (size != null) _size = size;

  final int wordCount = _size + 3;         // 3档6字、4档7字、5档8字
  final List<String> full = _nextSentence().split('');
  if (full.length > wordCount) {
    final int start = _random.nextInt(full.length - wordCount + 1);
    _target = full.sublist(start, start + wordCount);  // 随机连续片段
  } else {
    _target = full;
  }
  _sentence = _target.join();

  final List<String> pool = <String>[];
  for (final String s in _sentences) {
    pool.addAll(s.split(''));
  }
  pool.shuffle(_random);
  _cells = <String>[..._target];
  while (_cells.length < _size * _size) {
    final String fill = pool.removeLast();
    if (!_target.contains(fill)) _cells.add(fill);    // 干扰字不能和目标字重复
  }
  _cells.shuffle(_random);

  setState(() {
    _next = 0;
    _mistakes = 0;
    _elapsed = Duration.zero;
    _running = false;
    _finished = false;
  });
}
```

⚠️ **真实 BUG 复盘：干扰字可能把格子填满之前就抽光**。上面的 `while` 循环依赖 `pool.removeLast()`，如果池子空了会崩。这类"随机生成内容"的代码，一定要想清楚边界。项目里语料池有上千个字，实际不会耗尽，但换成小题库就必须加保护。

### 8.3 判题与计时

```dart
void _onCellTap(String word) {
  if (_finished) return;             // 已结束，忽略点击
  if (!_running) _start();           // 第一次点击才开始计时——避免读题时间算进去
  if (word == _target[_next]) {
    setState(() => _next++);
    if (_next >= _target.length) _complete();
  } else {
    setState(() => _mistakes++);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('下一个应该是「${_target[_next]}」'),
        duration: const Duration(milliseconds: 700),
      ),
    );
  }
}
```

📌 **细节见功力**：`if (!_running) _start()` 这一行决定了"读题阶段不计时"。如果放在 `_reset` 里直接开始计时，用户还没看懂句子时间就跑了。

### 8.4 结算：准确率、自适应、提交

```dart
Future<void> _complete() async {
  _stopwatch?.stop();
  _ticker?.cancel();
  final double seconds = (_stopwatch?.elapsed.inMilliseconds ?? 0) / 1000.0;
  setState(() { _finished = true; });

  final int totalTaps = _target.length + _mistakes;
  final double accuracy =
      totalTaps == 0 ? 100 : _target.length / totalTaps * 100;

  final AdaptiveOutcome outcome = await AdaptiveService.record(
    'text_schulte',
    good: _mistakes == 0 ? true : (_mistakes >= 2 ? false : null),
    minLevel: _minSize,
    maxLevel: _maxSize,
  );
  if (!mounted) return;               // ← await 之后检查 mounted
  setState(() {
    if (outcome.promoted || outcome.demoted) _size = outcome.level;
    _adaptiveHint = outcome.hint;
  });

  await submitTrainingResult(
    context,
    exerciseId: 'text_schulte',
    score: seconds,
    accuracy: accuracy,
    durationSec: _elapsed.inSeconds,
    title: '文字舒尔特完成',
    scoreText: findExercise('text_schulte')!.formatScore(seconds),
    details: <String>[
      '按序点出 ${_target.length} 字词 · 点错 $_mistakes 次',
      '格子 ${_size}×${_size} · 句子：${_target.join()}',
      outcome.promoted ? '自适应：已升到 ${_size}×${_size}' : outcome.hint,
    ],
    onRetry: () => _reset(size: _size),
  );
}
```

注意 `good` 参数是三态的：

| 表现 | 传入 | 含义 |
|---|---|---|
| 零失误 | `true` | 一次好表现 |
| 失误 ≥2 | `false` | 一次差表现 |
| 失误 1 次 | `null` | 中性，不累计 |

这就是"连续 3 次达标升级、连续 2 次吃力降档，中间不累计"的实现方式。

### 8.5 自适应规则的实现

```dart
// lib/services/adaptive_service.dart
static const int promoteAfter = 3;
static const int demoteAfter = 2;

static Future<AdaptiveOutcome> record(
  String exerciseId, {
  required bool? good,
  required int minLevel,
  required int maxLevel,
}) async {
  // 读 level / goodStreak / badStreak
  if (good == null) {
    goodStreak = 0;
    badStreak = 0;
    hint = '表现平稳，继续跟住节奏';
  } else if (good) {
    goodStreak++;
    badStreak = 0;
    if (goodStreak >= promoteAfter && level < maxLevel) {
      level++;
      goodStreak = 0;
      promoted = true;
      hint = '连续 $promoteAfter 次达标 · 升到第 $level 档';
    }
    // ...
  }
  // 写回 3 个 int，返回 outcome
}
```

📌 **用 3 个 int 存档位/好连击/差连击，不用 JSON**——代码注释里明确说明：读写更快。这是很实用的工程判断：**不是所有状态都值得序列化成复杂结构**。

### 8.6 ⚠️ 两个真实 BUG，值得记住

**BUG 1：数字广度的最后一位从不显示。** 定时器按间隔逐位显示，最后一位显示后立刻结算，实际展示时长是 0ms。修复方式：最后一位后追加一个 800ms 的单次 `Timer`，保证它真的被看到。

**BUG 2：视觉搜索里目标字符从没写进棋盘。** 每局随机选目标（数字或字母），但棋盘生成时忘了把目标写进去，导致用户永远找不到。修复：干扰池排除目标，并在目标格真正写入目标字符。

💡 **共同教训**：**随机生成 + 定时展示**的代码，最容易在"最后一个"和"目标本身"上出错。写完后问自己三个问题：

1. 目标真的在候选集里吗？
2. 最后一个元素真的被展示/处理了吗？
3. 结束后所有定时器都停了吗？

### 8.7 这一章的通用模板

把训练页抽象成公式：

```dart
class 某个训练页 extends StatefulWidget { ... }

class _某训练页State extends State<某个训练页> {
  // 1. 状态：档位、进度、错误数、计时器
  // 2. initState：读档位 → _reset
  // 3. dispose：取消所有 Timer / Controller
  // 4. _reset：出题 + 清空状态
  // 5. _start：开始计时
  // 6. _onTap：判定 + setState
  // 7. _complete：停表 + 算分 + 自适应 + submitTrainingResult
  // 8. build：Scaffold + SafeArea + Responsive + 组件
}
```

🛠 **练习 8-1**：照这个模板写一个"10 秒点数"页面：10 秒内点屏幕次数，结束后显示次数和准确率（假设无错误即 100%），调用 `submitTrainingResult`（`exerciseId: 'tap'`）提交。

---

## 第 9 章 存数据：本地持久化

### 9.1 `shared_preferences` 是什么

它是 Flutter 官方的轻量键值存储，底层在 Android 是 `SharedPreferences`（XML），在 iOS 是 `NSUserDefaults`。适合存：

- 设置项（主题、音量）
- 小量结构化数据（成绩历史）
- 用户偏好

不适合存大量数据或复杂关系——那种情况用 SQLite（如 `drift`）。

本项目**只依赖这一个第三方库**，所有数据都在本机，不上传。

### 9.2 成绩记录与 JSON

```dart
// lib/storage/result_store.dart
class ScoreRecord {
  ScoreRecord({
    required this.at,
    required this.score,
    this.accuracy,
    this.durationSec,
  });

  final DateTime at;
  final double score;
  final double? accuracy;
  final int? durationSec;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'at': at.millisecondsSinceEpoch,
        'score': score,
        'accuracy': accuracy,
        'duration': durationSec,
      };

  factory ScoreRecord.fromJson(Map<String, dynamic> json) => ScoreRecord(
        at: DateTime.fromMillisecondsSinceEpoch(json['at'] as int),
        score: (json['score'] as num).toDouble(),
        accuracy: json['accuracy'] == null
            ? null
            : (json['accuracy'] as num).toDouble(),
        durationSec: json['duration'] == null ? null : json['duration'] as int,
      );
}
```

📌 `shared_preferences` 只能存基本类型（String / int / double / bool / List<String>），所以自定义对象要转成 JSON 字符串：`jsonEncode(list)` 存，`jsonDecode` + `fromJson` 读。

注意 `(json['score'] as num).toDouble()`：JSON 解析出来的数字可能是 `int` 也可能是 `double`，先转 `num` 再 `toDouble()` 才安全。

### 9.3 单例 `ResultStore`

```dart
class ResultStore {
  ResultStore._();                                   // 私有构造
  static final ResultStore instance = ResultStore._(); // 全局唯一实例

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _store async {
    return _prefs ??= await SharedPreferences.getInstance();  // 缓存实例
  }

  String _historyKey(String exerciseId) => 'history_$exerciseId';
}
```

💡 类比：`ResultStore` 是"唯一的值班室"——APP 任何地方要存成绩都找它，不会有两个值班室各自记一套账。

`??=` 是"左边为 null 才赋值"，所以 `SharedPreferences.getInstance()` 只调用一次，后面复用缓存。

### 9.4 记录一次成绩

```dart
Future<bool> recordDetail(
  Exercise exercise,
  double score, {
  double? accuracy,
  int? durationSec,
}) async {
  final SharedPreferences prefs = await _store;
  final String id = exercise.id;
  final double? old = prefs.getDouble('best_$id');

  final bool improved = old == null ||
      (exercise.scoreDirection == ScoreDirection.higherIsBetter
          ? score > old
          : score < old);

  if (improved) await prefs.setDouble('best_$id', score);

  final int ownSessions = (prefs.getInt('sessions_$id') ?? 0) + 1;
  final int total = (prefs.getInt('total_sessions') ?? 0) + 1;
  await prefs.setInt('sessions_$id', ownSessions);
  await prefs.setInt('total_sessions', total);

  // 历史明细，最多保留 200 条
  final List<ScoreRecord> history = await historyOf(id);
  history.add(ScoreRecord(at: DateTime.now(), score: score,
      accuracy: accuracy, durationSec: durationSec));
  if (history.length > maxHistoryPerExercise) {
    history.removeRange(0, history.length - maxHistoryPerExercise);
  }
  await prefs.setString(_historyKey(id),
      jsonEncode(history.map((ScoreRecord r) => r.toJson()).toList()));

  return improved;
}
```

📌**关键设计**：用 `ScoreDirection` 决定"什么样的成绩算进步"。反应时 250ms 比 300ms 好（越小越好），答题 30 个比 25 个好（越大越好）。同一个存储函数，靠元数据区分两种口径。

📌 **防止无限膨胀**：历史最多 200 条。`shared_preferences` 把所有数据读进内存，无限增长会拖慢启动。

### 9.5 旧数据迁移

项目早期版本只存了 `best_xxx` 和 `sessions_xxx`，没有历史明细。新版本读取时会补一条"迁移记录"：

```dart
final double? oldBest = prefs.getDouble('best_$exerciseId');
if (oldBest == null) return <ScoreRecord>[];
final List<ScoreRecord> migrated = <ScoreRecord>[
  ScoreRecord(
    at: DateTime.now().subtract(const Duration(days: 30)),
    score: oldBest,
  ),
];
await prefs.setString(_historyKey(exerciseId),
    jsonEncode(migrated.map((ScoreRecord r) => r.toJson()).toList()));
```

💡 **类比**：搬家时老房子没有门牌号，就按记忆补一个。用户升级 APP 时不该丢失已有成绩。

### 9.6 主题偏好也存这里

```dart
static Future<void> setDarkMode(bool dark) async {
  darkMode = dark;
  darkNotifier.value = dark;                    // 通知 UI 重建
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.setBool(_prefKey, dark);
}
```

注意 `darkNotifier` 是 `ValueNotifier<bool>`：存储解决"记住用户选择"，通知器解决"立刻让界面生效"。**两件事，两个机制**。

🛠 **练习 9-1**：写一个计数器，用 `shared_preferences` 记住点击次数；`initState` 里读取，每次点击写入。重启 APP 后数字还在。

---

## 第 10 章 自定义绘制：让光点动起来（进阶）

训练 APP 里有大量"引导点沿轨迹移动"的需求：左右扫视、画圈、蛇形、画 8 字、平滑追踪。这些用普通 Widget 画不出来，需要 `CustomPaint`。

### 10.1 `CustomPaint` + `CustomPainter`

```dart
CustomPaint(
  painter: _EyeDotPainter(
    mode: _mode,
    progress: _controller.value,
    dotColor: AppTheme.reaction,
    dotScale: scale,
  ),
  child: Container(),   // 给画布撑出尺寸
)
```

`CustomPainter` 是你自己写的"画笔"：

```dart
class _EyeDotPainter extends CustomPainter {
  _EyeDotPainter({required this.mode, required this.progress,
    required this.dotColor, required this.dotScale});

  final _TrackMode mode;
  final double progress;   // 0.0 → 1.0，由 AnimationController 驱动
  final Color dotColor;
  final double dotScale;

  @override
  void paint(Canvas canvas, Size size) {
    // 在这里画轨迹和光点
  }

  @override
  bool shouldRepaint(covariant _EyeDotPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.dotScale != dotScale ||
        oldDelegate.mode != mode;
  }
}
```

📌 `shouldRepaint` 返回 true 才会重绘。漏写或写错，动画就不动——这是新手最常见的困惑。

### 10.2 用 `progress` 算光点位置

画圈本质上是一个数学公式：

```dart
final double angle = 2 * pi * t - pi / 2;
return Offset(
  center.dx + radius * cos(angle),
  center.dy + radius * sin(angle),
);
```

`t` 从 0 到 1，`angle` 从 -90° 转到 270°，光点就绕了一圈。8 字是利萨如曲线：

```dart
final double theta = 2 * pi * t;
return Offset(
  cx + rx * cos(theta),
  cy + 2 * ry * sin(theta) * cos(theta),   // Y 频率是 X 的两倍 → 8 字
);
```

💡 **类比**：`progress` 是乐谱上的小节号，数学公式是舞步。号数往前走，舞者（光点）就按舞步移动。

### 10.3 大屏适配：一个真实的完整案例

用户反馈：12.6 寸平板横屏上"画圈/8字移动太空，光标模糊"。根因是轨迹按训练区宽高铺满，平板横屏训练区又宽又扁（约 900×420），轨迹被拉成很长的扁椭圆；而光点半径固定 10px，相对大画布显得小。

项目用**三个纯函数**解决问题：

```dart
// lib/pages/speed/eye_tracking_page.dart:19
bool needsLoopLimit(Size size) =>
    size.width >= 600 && size.width / size.height >= 1.3;

double eyeLoopArenaSide(Size size) =>
    min(min(size.width, size.height), 440.0);

double eyeDotScale(Size size) =>
    (eyeLoopArenaSide(size) / 350).clamp(1.0, 1.6);
```

| 画布 | 比例 | 限幅？ | 结果 |
|---|---|---|---|
| 手机竖屏 350×420 | 0.83 | 否 | 满画布椭圆（原样） |
| 手机横屏 580×320 | 1.81 | 否（宽度 <600） | 满画布椭圆 |
| 平板横屏 900×420 | 2.14 | 是 | 居中正方形 420×420 |
| 平板竖屏 720×700 | 1.03 | 否 | 满画布椭圆 |

`_loopArena` 不触发时直接返回整个画布：

```dart
Rect _loopArena(Size size) {
  if (!needsLoopLimit(size)) {
    return Rect.fromLTWH(0, 0, size.width, size.height);
  }
  final double side = eyeLoopArenaSide(size);
  return Rect.fromCenter(
    center: Offset(size.width / 2, size.height / 2),
    width: side,
    height: side,
  );
}
```

光点半径、光晕、描边、高光、轨迹线宽全部乘以 `dotScale`，手机上是 1.0（完全不变），平板上按轨迹边长相对放大。

⚠️ **真实回归**：第一版限幅函数无条件取画布短边，把手机训练区 350×420 截成 350×350，画圈从椭圆变成小正方形。修复方式是加 `needsLoopLimit` 触发条件——**"大屏优化"必须显式判断大屏，不能默认所有设备都按大屏处理**。

### 10.4 为什么把规则抽成纯函数

```dart
bool needsLoopLimit(Size size) => ...;
double eyeLoopArenaSide(Size size) => ...;
double eyeDotScale(Size size) => ...;
```

这三个函数不依赖 `BuildContext`、不依赖 Widget、不依赖屏幕状态，输入 `Size` 输出值。好处：

1. **可以单元测试**：直接喂各种尺寸，断言结果。
2. **回归可控**：以后想调 440 上限或 1.3 比例，改一个常数，测试保证手机不受影响。
3. **读代码的人一眼看懂规则**，不用在几百行绘制代码里找。

📌 **工程原则**：**把"决策逻辑"从"绘制代码"里抽出来**。决策是纯函数，绘制只负责执行。

🛠 **练习 10-1**：写一个 `CustomPainter`，在画布中心画一个半径 40 的实心圆，外围画一个半径 60 的半透明光晕。用 `AnimationController` 让圆心沿水平方向来回移动。

---

## 第 11 章 测试：别让改动悄悄弄坏东西

### 11.1 三种测试

| 类型 | 测什么 | 项目例子 |
|---|---|---|
| 单元测试 | 纯函数、规则、数据 | `test/eye_tracking_layout_test.dart`、`test/passages_test.dart` |
| widget 测试 | 页面能不能渲染、点击后有没有变化 | `test/widget_test.dart` |
| 集成测试 | 完整流程跨页面（本项目暂未用） | — |

项目现有 4 个测试文件、26 项测试，命令：

```bash
flutter test --concurrency=1
```

### 11.2 单元测试：锁定纯函数

```dart
// test/eye_tracking_layout_test.dart（节选）
test('手机竖屏不限幅', () {
  expect(needsLoopLimit(const Size(350, 420)), isFalse);
  expect(eyeLoopArenaSide(const Size(350, 420)), 350);
});

test('平板横屏限幅到短边', () {
  expect(needsLoopLimit(const Size(900, 420)), isTrue);
  expect(eyeLoopArenaSide(const Size(900, 420)), 420);
});

test('光点放大系数在区间内', () {
  expect(eyeDotScale(const Size(350, 420)), 1.0);
  expect(eyeDotScale(const Size(1200, 900)), closeTo(440 / 350, 0.001));
});
```

📌 注意最后一项：`closeTo(440 / 350, 0.001)`。浮点数不能直接 `==` 比较，用 matcher `closeTo`；写表达式比写死近似值更不容易出错。

这个项目测试直接 `import 'package:whetstone/pages/speed/eye_tracking_page.dart'`——所以那些函数必须是顶层 public 函数，不能藏在 State 类里。**为了可测试而调整代码结构，是值得的。**

### 11.3 widget 测试：模拟用户操作

```dart
// test/widget_test.dart（节选）
testWidgets('首页展示训练类别入口', (WidgetTester tester) async {
  await tester.pumpWidget(const WhetstoneApp());
  await tester.pumpAndSettle();          // 等动画和异步都结束

  expect(find.text('速读训练'), findsOneWidget);
  expect(find.text('专注力训练'), findsOneWidget);
  expect(find.text('记忆力训练'), findsOneWidget);
});

testWidgets('点击类别进入练习列表', (WidgetTester tester) async {
  await tester.pumpWidget(const WhetstoneApp());
  await tester.pumpAndSettle();

  await tester.tap(find.text('速读训练'));
  await tester.pumpAndSettle();

  expect(find.text('固定点凝视'), findsOneWidget);
  expect(find.text('眼动追踪'), findsOneWidget);
});
```

| 方法 | 作用 |
|---|---|
| `pumpWidget` | 把页面挂到测试环境里 |
| `pumpAndSettle` | 推进帧直到没有待处理的动画/定时器 |
| `find.text` | 按文字找 Widget |
| `tester.tap` | 模拟点击 |
| `expect(..., findsOneWidget)` | 断言找到一个 |

### 11.4 数据测试：守住语料质量

`test/passages_test.dart` 检查 100 篇短文的结构：标题唯一、正文字数区间、每题 3 个选项、答案下标合法、避重抽篇。这类测试的意义在于：**语料是纯数据，靠人眼审不完，靠脚本一秒搞定**。

```dart
expect(p.charCount, allOf(greaterThanOrEqualTo(150), lessThanOrEqualTo(380)),
    reason: '${p.title} 正文 ${p.charCount} 字');
```

⚠️ 踩过的坑：`inRange` 不是 Flutter 内置的 matcher（要用 `allOf(greaterThanOrEqualTo(...), lessThanOrEqualTo(...))`）；`Random` 是 class 不能直接 `implements`（要用 `Random(seed)` 创建实例）。

### 11.5 ⚠️ 两个环境问题

1. **代理拦截 localhost**：见 1.2 节，测试前清代理。
2. **并发模式漏加载新测试文件**：本项目用 `flutter test --concurrency=1` 才稳定跑全 26 项。

📌 **教训**：测试数字对不上时，不要只看"All tests passed"——要看实际跑了多少项、有没有包含你新加的文件。

🛠 **练习 11-1**：给你在练习 4-1 写的卡片写 widget 测试，断言卡片标题出现、点击后能跳到目标页。

---

## 第 12 章 打包发布

### 12.1 三种构建模式

| 模式 | 特点 | 用途 |
|---|---|---|
| debug | 热重载、断言开启、体积大、慢 | 日常开发 |
| profile | 关闭断言、保留性能分析 | 性能调优 |
| release | 全优化、最小体积、无调试信息 | 发给用户 |

### 12.2 打包命令

```bash
flutter build apk --release
```

产物位置：

```
build/app/outputs/flutter-apk/app-release.apk
```

本项目的 release 包约 49 MB（包含多个 ABI 的原生库）。想减小体积可以打分裂包：

```bash
flutter build apk --release --split-per-abi
```

### 12.3 Android 配置里要看的几行

```kotlin
// android/app/build.gradle.kts
defaultConfig {
    applicationId = "com.whetstone.whetstone"
    minSdk = flutter.minSdkVersion
    targetSdk = flutter.targetSdkVersion
    versionCode = flutter.versionCode       // 来自 pubspec 的 +1
    versionName = flutter.versionName       // 来自 pubspec 的 0.1.0
}

buildTypes {
    release {
        signingConfig = signingConfigs.getByName("debug")
    }
}
```

⚠️ **当前 release 用的是 debug 签名**，可以装机调试，但**上架应用商店必须换成正式 keystore**。这是待办事项，不是可直接发布的最终状态。

📌 改 `pubspec.yaml` 的 `version: 0.1.0+1` 会同时改 `versionName` 和 `versionCode`——不需要去 Gradle 里改两遍。

### 12.4 本项目真实的构建环境

```
Flutter 3.50.1 stable / Dart 3.14.0
AGP 9.3.1 / Kotlin 2.4.20 / Gradle 9.5.0
Java 17
```

⚠️ 环境版本不匹配是 Flutter 构建失败的头号原因。看到 `Unsupported class file major version` 这类报错，先核对 Java 版本；看到 Gradle 插件冲突，先核对 AGP / Kotlin / Gradle 三者兼容性。

### 12.5 备份习惯

本项目每次改代码前都会备份当前 APK：

```bash
cp build/app/outputs/flutter-apk/app-release.apk \
  "backup/app-release-v0.10-before-phone-regression-fix-$(date +%Y%m%d-%H%M%S).apk"
```

💡 **类比：改代码前拍一张"改之前的照片"。** 新版本有问题时，能立刻回退到可用状态，而不是对着坏掉的包从头查。

### 12.6 iOS 打包

iOS 需要在 macOS + Xcode 环境下：

```bash
flutter build ios --release
```

Windows 环境下无法直接产出 IPA。本项目的 `ios/` 目录已生成并配置了图标，但在 Windows 上只能写 iOS 代码，不能编译验证。

🛠 **练习 12-1**：打一个 release APK，记下体积；改 `pubspec.yaml` 的 `version` 为 `0.1.1+2`，再打一次，确认 `versionName` 变化（可用 `aapt dump badging` 或安装后看应用信息）。

---

## 第 13 章 如何继续：把自己的想法做成训练

### 13.1 新增一项训练只需三步

README 里写得很清楚：

1. **页面**：在 `lib/pages/<类别>/` 下新建 `xxx_page.dart`，按第 8 章的模板写。
2. **数据**：在 `lib/data/exercises.dart` 加一个路由常量 `AppRoutes.xxx`，并在对应类别的 `exercises` 列表里加一个 `Exercise(...)`。
3. **注册**：在 `lib/app.dart` 的 `routes` 里加一行映射。

完成这三步后，这些会**自动生效**：

- 首页/类别页卡片
- 最佳成绩显示
- 结果弹层与成绩持久化
- 每日计划抽取
- 成长统计

📌 这就是"数据驱动 + 公共组件"的复利：**前期把地基打扎实，后期加功能几乎不用碰老代码。**

### 13.2 推荐学习路线

| 阶段 | 学什么 | 在本项目里对应 |
|---|---|---|
| 入门 | Dart 基础、Widget、布局、setState | 第 2～5 章 |
| 进阶 | 路由、数据模型、组件拆分 | 第 6～7 章 |
| 实战 | 完整页面闭环、存储、自适应 | 第 8～9 章 |
| 提高 | 自定义绘制、动画、响应式 | 第 10 章 + `responsive.dart` |
| 工程化 | 测试、静态分析、打包、备份 | 第 11～12 章 |
| 下一步 | 状态管理（Riverpod/Bloc）、性能优化、国际化、云端同步 | 本项目暂未用，按需引入 |

📌 **不要一上来就学状态管理框架**。本 APP 34 项训练全靠 `setState` + 公共函数就够了。等你真正遇到"跨页面共享状态难以传递"的痛点，再引入框架，理解会深得多。

### 13.3 常见错误清单（来自本项目的真实踩坑）

| 现象 | 根因 | 解决 |
|---|---|---|
| Gradle 下载卡死 | 仓库连不上 | 项目级配阿里云镜像 |
| `flutter test` 挂起 | 代理拦截 localhost websocket | 清代理 / 配 NO_PROXY |
| 新测试文件没跑 | 并发模式漏加载 | `--concurrency=1` |
| `RenderFlex overflowed` | 子 Widget 总宽超出父级 | `Expanded` / `FittedBox` / 允许折行 |
| `RenderFlex non-zero flex...unbounded` | 在无限宽处用了 Expanded | 给确定宽度或去掉 Expanded |
| 动画只播一次就结算 | `forward(from:0)` 触发状态回调重入 | 加 `_suppressStatus` 抑制标志 |
| 手机画圈被压成正方形 | 大屏限幅无条件生效 | 加 `needsLoopLimit` 触发条件 |
| 目标字符永远点不到 | 生成棋盘时没写入目标 | 干扰池排除目标 + 目标格写入 |
| 最后一位数字没显示 | 显示后立即结算 | 追加 800ms 单次 Timer |
| 长标签被拆成竖排字 | Row 空间不足自动折行 | `LayoutBuilder` 测宽 + 折行网格 |
| 深色模式切了没变 | 只改变量没通知 UI | `ValueNotifier` + `setState` |
| 成绩口径不一致 | 各页面自己算 | 统一 `submitTrainingResult` |

### 13.4 最后一句

Flutter 的学习曲线不在语言本身，而在**"Widget 树 + 状态驱动"这种思维方式的转换**。一旦你接受"界面是状态的函数"，后面的路由、组件、测试、打包都只是细节。

把「砺石」的 `lib/pages/speed/text_schulte_page.dart` 从头到尾读三遍——第一遍看结构，第二遍看状态怎么流，第三遍看每一处 `if (!mounted)` 和 `dispose`。这三遍胜过任何教程。

---

## 附录 A 命令速查

```bash
# 环境检查
flutter doctor

# 依赖
flutter pub get
flutter pub upgrade

# 开发
flutter run
flutter run --release

# 质量检查
flutter analyze
flutter test --concurrency=1
flutter test test/passages_test.dart      # 只跑某个文件

# 打包
flutter build apk --release
flutter build apk --release --split-per-abi
flutter build ios --release              # 仅 macOS

# 清理构建缓存（构建诡异失败时）
flutter clean
```

**本项目测试专用**（清代理）：

```bash
env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy \
  NO_PROXY="localhost,127.0.0.1" \
  "D:/software/flutter/bin/flutter.bat" test --concurrency=1
```

---

## 附录 B 项目文件地图

| 路径 | 职责 |
|---|---|
| `lib/main.dart` | 入口、主题恢复、屏幕方向 |
| `lib/app.dart` | MaterialApp、31 个路由 |
| `lib/theme/app_theme.dart` | 配色、深浅主题、主题持久化 |
| `lib/theme/responsive.dart` | 平板/手机适配 |
| `lib/models/exercise.dart` | Exercise / TrainingCategory / ScoreDirection |
| `lib/data/exercises.dart` | AppRoutes + 6 类 34 项数据 |
| `lib/data/passages.dart` | 100 篇短文 + 400 道题 |
| `lib/storage/result_store.dart` | 成绩持久化 |
| `lib/services/adaptive_service.dart` | 升降档规则 |
| `lib/services/daily_plan_service.dart` | 每日 3 项 |
| `lib/widgets/common.dart` | 公共组件 + 统一提交 |
| `lib/pages/home_page.dart` | 首页 |
| `lib/pages/category_page.dart` | 类别页 |
| `lib/pages/speed/` | 速读 12 页（含眼动追踪、文字舒尔特） |
| `lib/pages/focus/` | 专注力 4 页 |
| `lib/pages/memory/` | 瞬时记忆 4 页 + 记忆力 3 页 |
| `lib/pages/vision/` | 动态视力 4 页 |
| `lib/pages/brain/` | 脑力 7 页 |
| `test/` | 4 个测试文件 / 26 项 |
| `android/app/build.gradle.kts` | Android 打包配置 |
| `docs/` | 竞品分析、优化审计、本教程 |

---

## 附录 C 术语表

| 术语 | 含义 |
|---|---|
| Widget | Flutter 界面基本单元，不可变的"描述" |
| State | Widget 的可变数据；状态变 → 界面重建 |
| `setState` | 通知 Flutter "状态变了，请重建" |
| `BuildContext` | 当前 Widget 在树中的位置，用来找主题、路由、尺寸 |
| `Scaffold` | Material 风格页面的标准骨架 |
| dp | 逻辑像素，与设备物理像素无关 |
| `Future` | 未来才会给出的值（异步结果） |
| `async` / `await` | 声明异步函数 / 等待异步结果 |
| `mounted` | State 是否还挂在树上 |
| pubspec.yaml | 项目配置与依赖清单 |
| `analyze` | 静态检查，不运行代码找问题 |
| ABI | 应用二进制接口，不同 CPU 架构需要不同的原生库 |

---

## 附录 D 练习提示

- **练习 2-1**：`ms < 1000 ? '$ms ms' : '${(ms / 1000).toStringAsFixed(1)} s'`
- **练习 3-1**：`ElevatedButton(onPressed: () => print('开始训练'), child: Text('开始'))`
- **练习 2-1**：`ms < 1000 ? '$ms ms' : '${(ms / 1000).toStringAsFixed(1)} s'`。注意字符串插值里再套 `{}` 时不要漏掉外面的单引号。
- **练习 4-1**：参考 `home_page.dart` 的 `_buildCategoryCard`，把 `category.icon` 换成你自己的图标。
- **练习 5-1**：`Timer.periodic(const Duration(seconds: 1), (t) { ... if (left <= 0) t.cancel(); })`；颜色用 `left <= 3 ? AppTheme.wrong : AppTheme.textPrimary`。
- **练习 6-1**：注意 `Exercise` 的 `required` 字段一个都不能少；`scoreUnit` 填 `'次'`，`scoreDirection` 填 `ScoreDirection.higherIsBetter`。
- **练习 7-1**：`StatelessWidget` 的 `build` 里返回 `Container(color: color, child: Text('你好，$name'))`。
- **练习 8-1**：用 `Timer.periodic` 每 100ms 加 1，到 10 秒取消；`exerciseId: 'tap'` 直接复用数据层已有元数据。
- **练习 9-1**：`prefs.setInt('clicks', _count)`；读取用 `prefs.getInt('clicks') ?? 0`。
- **练习 10-1**：`canvas.drawCircle(Offset(cx, cy), 40, Paint()..color = Colors.blue)`；光晕用更大半径 + `withOpacity(0.2)` 半透明 Paint。
- **练习 11-1**：用 `find.text('你的卡片标题')` 和 `tester.tap`。
- **练习 12-1**：`version: 0.1.1+2`；安装到设备后到「设置 → 应用信息」看版本号。

---

> **文档版本**：对应「砺石」v0.10（语料扩充 + 眼动追踪大屏适配之后）。
> **代码出处**：所有片段均摘自 `E:/code/agent_stu/self/Whetstone` 的实际源码。教程中的示例为教学目的做了节选，结构、命名与逻辑与仓库一致。
