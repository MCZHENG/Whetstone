import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 全局配色与主题。所有颜色写成 8 位 ARGB，避免 withOpacity 的版本差异。
///
/// 浅色/深色共用同一套强调色；背景、表面、文字、分割线四类基础色
/// 按当前模式取值。所有页面统一引用 [AppTheme] 的静态 getter，
/// 切换主题时 MaterialApp 重建即可全量生效。
class AppTheme {
  /// 当前是否深色模式（持久化见 [setDarkMode] 与 [loadThemeMode]）。
  static bool darkMode = false;

  /// 主题变更通知器。切换后 MaterialApp 重建，全部页面随之刷新。
  static final ValueNotifier<bool> darkNotifier = ValueNotifier<bool>(false);

  static const String _prefKey = 'dark_mode';

  /// 切换深色模式并持久化。
  static Future<void> setDarkMode(bool dark) async {
    darkMode = dark;
    darkNotifier.value = dark;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, dark);
  }

  /// 启动时恢复上次选择的主题。
  static Future<void> loadThemeMode() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    darkMode = prefs.getBool(_prefKey) ?? false;
    darkNotifier.value = darkMode;
  }

  // —— 基础色（随主题切换） ——
  static Color get background =>
      darkMode ? const Color(0xFF15171E) : const Color(0xFFF6F7FB);
  static Color get surface =>
      darkMode ? const Color(0xFF1F222B) : const Color(0xFFFFFFFF);
  static Color get textPrimary =>
      darkMode ? const Color(0xFFECEFF5) : const Color(0xFF1F2430);
  static Color get textSecondary =>
      darkMode ? const Color(0xFFB6BCCB) : const Color(0xFF616878);
  static Color get divider =>
      darkMode ? const Color(0xFF2C303C) : const Color(0xFFE8EAF2);

  // —— 全局语义色（对/错/等待，跨训练统一）——
  static const Color correct = Color(0xFF15803D); // 正确 / 肯定：绿（白字对比度 5.01:1，满足 WCAG AA）
  static const Color wrong = Color(0xFFDC2626); // 错误 / 否定：红
  static const Color waiting = Color(0xFF6B7280); // 等待 / 准备：灰

  // —— 强调色（两套主题共用） ——
  static const Color primary = Color(0xFF4F46E5);

  static const Color reaction = Color(0xFFFF6B6B);
  static const Color schulte = Color(0xFF4F46E5);
  static const Color math = Color(0xFFF59E0B);
  static const Color tap = Color(0xFF10B981);
  static const Color eye = Color(0xFF6366F1);
  static const Color flash = Color(0xFF8B5CF6);
  static const Color flow = Color(0xFF0891B2);
  static const Color chunk = Color(0xFFD946EF);
  static const Color spanWiden = Color(0xFFF97316);
  // 速读闭环（实战 / 水平测试 / 消除音读 / 整体感知）
  static const Color speedPractice = Color(0xFF4338CA);
  static const Color levelTest = Color(0xFFB91C1C);
  static const Color antiSub = Color(0xFFCA8A04);
  static const Color holistic = Color(0xFF6D28D9);
  static const Color breath = Color(0xFF14B8A6);
  static const Color pomodoro = Color(0xFFEF4444);
  static const Color search = Color(0xFF3B82F6);
  static const Color stroop = Color(0xFFF43F5E);
  static const Color matrix = Color(0xFF0EA5E9);
  static const Color digit = Color(0xFF8B5CF6);
  static const Color nback = Color(0xFFEC4899);
  static const Color grouping = Color(0xFF22C55E);
  static const Color fixedGaze = Color(0xFF0D9488);
  static const Color smoothPursuit = Color(0xFF0284C7);
  static const Color saccade = Color(0xFFEA580C);
  static const Color dynamicTarget = Color(0xFF7C3AED);
  static const Color vor = Color(0xFFDB2777);
  // 记忆力训练（资料库「记忆力训练卡」）
  static const Color recall = Color(0xFF0F766E);
  static const Color pair = Color(0xFFC026D3);
  static const Color palace = Color(0xFFB45309);
  // 脑力/手脑协调新增
  static const Color switching = Color(0xFFE11D48);
  static const Color rotation = Color(0xFF2563EB);
  static const Color fingerSeq = Color(0xFF7C3AED);
  static const Color alternation = Color(0xFF059669);
  // 手眼协调：追光命中
  static const Color handEye = Color(0xFF0E7490);
  // 约束推理：线索推理
  static const Color logic = Color(0xFF9333EA);

  static const double radius = 20.0;
  static const double pagePadding = 20.0;

  static ThemeData get light {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
      surface: background,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: textPrimary),
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      textTheme: TextTheme(
        bodyLarge: TextStyle(color: textPrimary),
        bodyMedium: TextStyle(color: textPrimary),
        bodySmall: TextStyle(color: textSecondary),
      ),
      splashFactory: InkRipple.splashFactory,
    );
  }

  static ThemeData get dark {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.dark,
      surface: background,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: textPrimary),
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      textTheme: TextTheme(
        bodyLarge: TextStyle(color: textPrimary),
        bodyMedium: TextStyle(color: textPrimary),
        bodySmall: TextStyle(color: textSecondary),
      ),
      splashFactory: InkRipple.splashFactory,
    );
  }

  /// 圆形图标底色的柔和版本。
  static Color tint(Color color) => Color.fromRGBO(
        color.red,
        color.green,
        color.blue,
        darkMode ? 0.22 : 0.12,
      );
}
