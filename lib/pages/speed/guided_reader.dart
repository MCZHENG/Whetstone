import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// 把文本按固定字数切块，供引导块阅读使用。
List<String> splitBlocks(String text, int blockLen) {
  final List<String> result = <String>[];
  int start = 0;
  while (start < text.length) {
    final int end = min(start + blockLen, text.length);
    result.add(text.substring(start, end));
    start = end;
  }
  return result;
}

/// 引导块阅读展示：整段文本平铺，当前块以色块高亮，眼睛跟着色块走。
class BlockHighlightText extends StatelessWidget {
  BlockHighlightText({
    super.key,
    required this.blocks,
    required this.current,
    required this.color,
    this.fontSize = 17,
  });

  final List<String> blocks;
  final int current; // 当前高亮的块下标
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final Paint highlight = Paint()..color = AppTheme.tint(color);
    final Paint transparent = Paint()..color = const Color(0x00000000);

    final List<TextSpan> spans = <TextSpan>[];
    for (int i = 0; i < blocks.length; i++) {
      spans.add(
        TextSpan(
          text: blocks[i],
          style: TextStyle(
            fontSize: fontSize,
            height: 2.0,
            letterSpacing: 0.5,
            color: AppTheme.textPrimary,
            background: i == current ? highlight : transparent,
          ),
        ),
      );
    }

    return Text.rich(
      TextSpan(children: spans),
      textAlign: TextAlign.justify,
    );
  }
}
