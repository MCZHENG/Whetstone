import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/pages/speed/eye_tracking_page.dart';

void main() {
  group('眼动追踪大屏适配', () {
    test('手机画布不触发限幅，画圈/8字保持满画布椭圆', () {
      // 手机竖屏训练区典型 350×420（宽<高）
      expect(needsLoopLimit(const Size(350, 420)), isFalse);
      // 手机横屏训练区约 580×320，宽度不够 600 门槛，也不限幅
      expect(needsLoopLimit(const Size(580, 320)), isFalse);
    });

    test('平板横屏明显扁时触发限幅，竖屏不触发', () {
      // 12.6 寸平板横屏训练区 900×420
      expect(needsLoopLimit(const Size(900, 420)), isTrue);
      // 平板竖屏 720×700，接近正方形，不触发
      expect(needsLoopLimit(const Size(720, 700)), isFalse);
    });

    test('限幅后边长为画布短边、上限 440', () {
      expect(eyeLoopArenaSide(const Size(900, 420)), 420);
      expect(eyeLoopArenaSide(const Size(900, 700)), 440);
      expect(eyeLoopArenaSide(const Size(1200, 900)), 440);
    });

    test('光点放大系数：手机维持 1.0，平板放大且不超 1.6', () {
      // 手机短边 350 → 350/350 = 1.0
      expect(eyeDotScale(const Size(350, 420)), 1.0);
      // 平板横屏短边 420 → 1.2
      expect(eyeDotScale(const Size(900, 420)), closeTo(1.2, 0.001));
      // 超大屏边长被 440 上限截断 → 440/350 ≈ 1.257（1.6 是防御性上限）
      expect(eyeDotScale(const Size(1200, 900)), closeTo(440 / 350, 0.001));
    });

    test('限幅边长恒不超过画布短边，避免光点跑出训练区', () {
      for (final Size s in <Size>[
        const Size(320, 300),
        const Size(390, 620),
        const Size(900, 420),
        const Size(1280, 800),
      ]) {
        expect(eyeLoopArenaSide(s), lessThanOrEqualTo(min(s.width, s.height)));
      }
    });
  });
}
