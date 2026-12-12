import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:whetstone/pages/speed/holistic_page.dart';

void main() {
  group('整体感知选项生成', () {
    test('3~14 每个数量都必须出现在选项中且选项恰好 4 个不重复', () {
      for (int count = 3; count <= 14; count++) {
        final List<int> opts = holisticOptionValues(count);
        expect(opts.length, 4, reason: '$count 个时应给出 4 个选项');
        expect(opts.toSet().length, 4, reason: '$count 个时选项不应重复');
        expect(opts.contains(count), isTrue,
            reason: '$count 个时正确数量必须出现在选项里');
        for (final int o in opts) {
          expect(o >= 1, isTrue, reason: '选项不应出现 0 或负数');
        }
      }
    });

    test('邻近干扰项与正确答案差值合理', () {
      for (int count = 4; count <= 12; count++) {
        final List<int> opts = holisticOptionValues(count);
        for (final int o in opts) {
          expect((o - count).abs() <= 3, isTrue,
              reason: '$count 的干扰项 $o 不应离得太远');
        }
      }
    });

    test('题目数量从不低于 3：单图形不需要「整体感知」，选项里本就不该有 1', () {
      for (int count = 3; count <= 14; count++) {
        expect(holisticOptionValues(count).contains(1), isFalse,
            reason: '$count 个图形时不应出现「1」这个干扰项');
      }
    });
  });

  group('整体感知方格布局', () {
    test('方格边长取可用宽高较小值，恒为正方形且不超出容器', () {
      for (final Size s in <Size>[
        const Size(360, 640), // 手机竖屏：宽是短板
        const Size(360, 300), // 矮容器：高是短板
        const Size(800, 480), // 平板横屏：高是短板
        const Size(240, 240),
      ]) {
        final double side = holisticGridSide(s);
        expect(side, lessThanOrEqualTo(s.width), reason: '$s 不应超出宽度');
        expect(side, lessThanOrEqualTo(s.height), reason: '$s 不应超出高度');
        expect(side, greaterThan(0));
      }
    });

    test('4×4 全部落在方格内：每格尺寸为正且四行总高不超过方格', () {
      for (final double side in <double>[240, 300, 360, 440]) {
        const int grid = 4;
        const double spacing = 8;
        const double padding = 14;
        final double content = side - padding * 2;
        final double cell = (content - spacing * (grid - 1)) / grid;
        expect(cell, greaterThan(0), reason: 'side=$side 格子尺寸应为正');
        final double total = cell * grid + spacing * (grid - 1);
        expect(total, lessThanOrEqualTo(content + 0.01),
            reason: 'side=$side 四行不应超出方格内容区');
      }
    });

    test('图标尺寸限幅 22~44，随方格单调增大', () {
      expect(holisticIconSize(120), greaterThanOrEqualTo(22));
      expect(holisticIconSize(900), lessThanOrEqualTo(44));
      expect(holisticIconSize(200), lessThan(holisticIconSize(400)));
    });
  });
}
