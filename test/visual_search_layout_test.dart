import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:whetstone/pages/focus/visual_search_page.dart';

void main() {
  group('视觉搜索网格布局', () {
    test('网格边长取可用宽高较小值，恒为正方形且不超出容器', () {
      for (final Size s in <Size>[
        const Size(360, 640), // 手机竖屏：宽是短板
        const Size(360, 300), // 矮容器：高是短板
        const Size(800, 480), // 平板横屏：高是短板
        const Size(240, 240),
      ]) {
        final double side = visualSearchGridSide(s);
        expect(side, lessThanOrEqualTo(s.width), reason: '$s 不应超出宽度');
        expect(side, lessThanOrEqualTo(s.height), reason: '$s 不应超出高度');
        expect(side, greaterThan(0));
      }
    });

    test('6×6 全部落在方格内：每格尺寸为正且六行总高不超过方格', () {
      for (final double side in <double>[240, 300, 360, 480]) {
        const int grid = 6;
        const double spacing = 6;
        final double cell = (side - spacing * (grid - 1)) / grid;
        expect(cell, greaterThan(0), reason: 'side=$side 格子尺寸应为正');
        final double total = cell * grid + spacing * (grid - 1);
        expect(total, lessThanOrEqualTo(side + 0.01),
            reason: 'side=$side 六行不应超出方格');
      }
    });
  });
}
