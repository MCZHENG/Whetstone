import 'package:flutter/material.dart';

/// 平板/手机响应式工具。不依赖第三方库，按屏宽分档。
/// 12.6 寸平板逻辑宽度约 800dp（竖屏）/ 1280dp（横屏），手机约 360–430dp。
class Responsive {
  const Responsive._();

  /// 最短边 >= 600dp 视为平板。
  static bool isTablet(BuildContext context) {
    return MediaQuery.sizeOf(context).shortestSide >= 600;
  }

  /// 内容区最大宽度：平板上限制并居中，避免拉成一整条。
  static double? contentMaxWidth(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    if (width >= 1000) return 960.0;
    if (width >= 600) return 720.0;
    return null;
  }

  /// 训练页通用内容区：手机上占满，平板上限宽居中。
  static Widget wrap(
    BuildContext context, {
    required Widget child,
    EdgeInsets? padding,
  }) {
    final double? maxWidth = contentMaxWidth(context);
    Widget content = child;
    if (maxWidth != null) {
      content = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
    }
    if (padding != null) {
      content = Padding(padding: padding, child: content);
    }
    return content;
  }

  /// 网格列数：手机 2 列，平板竖屏 3 列，平板横屏 4 列。
  static int gridColumns(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    if (width >= 1000) return 4;
    if (width >= 600) return 3;
    return 2;
  }

  /// 平板上把固定尺寸按 1.25 倍放大，手机保持原样。
  static double scale(BuildContext context, double value) {
    return isTablet(context) ? value * 1.25 : value;
  }

  /// 响应式左右边距：手机上用标准边距，平板上把内容压到 960/720dp 居中。
  /// 训练页把 Padding 的左右值换成它，就能自动限宽，无需改各页结构。
  static double horizontalPadding(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    if (width >= 1000) return (width - 960) / 2;
    if (width >= 600) return (width - 720) / 2;
    return 20.0;
  }
}
