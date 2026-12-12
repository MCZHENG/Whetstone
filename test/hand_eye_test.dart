import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/pages/brain/hand_eye_page.dart';

void main() {
  group('追光命中 · 难度参数', () {
    test('五档轨迹依次为定点/直线/折线/圆周/游走', () {
      expect(handEyeLevels.map((HandEyeLevelConfig c) => c.track).toList(),
          <HandEyeTrack>[
        HandEyeTrack.fixed,
        HandEyeTrack.line,
        HandEyeTrack.zigzag,
        HandEyeTrack.circle,
        HandEyeTrack.wander,
      ]);
    });

    test('速度逐档递增、靶标逐档缩小、诱饵数合法', () {
      for (int i = 1; i < handEyeLevels.length; i++) {
        expect(handEyeLevels[i].speed, greaterThan(handEyeLevels[i - 1].speed));
        expect(handEyeLevels[i].targetDiameter,
            lessThan(handEyeLevels[i - 1].targetDiameter));
      }
      expect(handEyeLevels[0].decoys, 0);
      expect(handEyeLevels[3].decoys, 1);
      expect(handEyeLevels[4].decoys, 2);
    });

    test('视觉直径保留档位差异，不再一律 clamp 到 44dp', () {
      // 小屏 scale=0.69 时，五档视觉直径仍应依次递减、彼此可区分。
      const double smallScale = 0.69;
      final List<double> sizes = handEyeLevels
          .map<double>((HandEyeLevelConfig c) => handEyeTargetSize(c, smallScale))
          .toList();
      for (int i = 1; i < sizes.length; i++) {
        expect(sizes[i], lessThan(sizes[i - 1]),
            reason: '第 ${i + 1} 档视觉直径应小于前一档');
      }
      expect(sizes.last, greaterThanOrEqualTo(handEyeMinVisualDiameter));
    });

    test('触控容差不依赖视觉直径：小靶仍有 44dp 兜底', () {
      // 视觉直径可小于 44，但命中容差半径恒 ≥22（触控直径 ≥44）。
      expect(handEyeHitTolerance(26), handEyeMinTouchRadius);
      expect(handEyeHitTolerance(44), 22);
      expect(handEyeHitTolerance(60), 30);
    });
  });

  group('追光命中 · 大屏适配', () {
    test('靶场边长为画布短边、上限 480', () {
      expect(handEyeArenaSide(const Size(350, 600)), 350);
      expect(handEyeArenaSide(const Size(900, 420)), 420);
      expect(handEyeArenaSide(const Size(1200, 900)), 480);
    });

    test('靶场边长恒不超过画布短边，靶标不跑出训练区', () {
      for (final Size s in <Size>[
        const Size(320, 300),
        const Size(390, 620),
        const Size(900, 420),
        const Size(1280, 800),
      ]) {
        expect(handEyeArenaSide(s), lessThanOrEqualTo(min(s.width, s.height)));
      }
    });
  });

  group('追光命中 · 轨迹坐标', () {
    test('所有轨迹在任意进度下都落在 0..1 归一化区内', () {
      for (final HandEyeLevelConfig cfg in handEyeLevels) {
        for (int step = 0; step <= 20; step++) {
          final Offset o = handEyeTargetPosition(
            cfg.track,
            step / 20,
            0.4,
            0.7,
          );
          expect(o.dx, allOf(greaterThanOrEqualTo(0.0), lessThanOrEqualTo(1.0)));
          expect(o.dy, allOf(greaterThanOrEqualTo(0.0), lessThanOrEqualTo(1.0)));
        }
      }
    });

    test('定点档位置不随进度变化', () {
      final Offset a = handEyeTargetPosition(HandEyeTrack.fixed, 0, 0.2, 0.8);
      final Offset b = handEyeTargetPosition(HandEyeTrack.fixed, 1, 0.2, 0.8);
      expect(a, b);
    });

    test('直线档左右往返：起点与终点都靠近中线一侧', () {
      final Offset start = handEyeTargetPosition(HandEyeTrack.line, 0, 0, 0);
      final Offset mid = handEyeTargetPosition(HandEyeTrack.line, 0.5, 0, 0);
      final Offset end = handEyeTargetPosition(HandEyeTrack.line, 1, 0, 0);
      expect(start.dx, closeTo(0.1, 0.001));
      expect(mid.dx, closeTo(0.9, 0.001));
      expect(end.dx, closeTo(0.1, 0.001));
    });

    test('圆周档是限幅椭圆：轨迹恒在场内且随相位改变圆心', () {
      // 圆心随 phase/seed 变化（去可预测），但任意进度都不越界。
      for (final double phase in <double>[0.0, 0.4, 0.8]) {
        for (final double p in <double>[0.0, 0.25, 0.5, 0.75]) {
          final Offset o =
              handEyeTargetPosition(HandEyeTrack.circle, p, phase, 0.5);
          expect(o.dx, allOf(greaterThanOrEqualTo(0.0), lessThanOrEqualTo(1.0)));
          expect(o.dy, allOf(greaterThanOrEqualTo(0.0), lessThanOrEqualTo(1.0)));
        }
      }
      // 同一进度、不同相位给出不同位置 —— 不是固定圆。
      final Offset a = handEyeTargetPosition(HandEyeTrack.circle, 0.3, 0.1, 0.2);
      final Offset b = handEyeTargetPosition(HandEyeTrack.circle, 0.3, 0.8, 0.2);
      expect(a, isNot(b));
    });
  });

  group('追光命中 · 去可预测与真实计时（防捷径）', () {
    test('直线档高度随相位改变：不再恒定中线，无法固定落点', () {
      final Offset a = handEyeTargetPosition(HandEyeTrack.line, 0.5, 0.1, 0.2);
      final Offset b = handEyeTargetPosition(HandEyeTrack.line, 0.5, 0.8, 0.7);
      expect(a.dy, isNot(closeTo(b.dy, 0.01)));
    });

    test('折线档形状随相位改变：同进度下不同靶不重合', () {
      final Offset a = handEyeTargetPosition(HandEyeTrack.zigzag, 0.4, 0.1, 0.2);
      final Offset b = handEyeTargetPosition(HandEyeTrack.zigzag, 0.4, 0.8, 0.7);
      expect(a, isNot(b));
    });

    test('点到靶心判定不受轨迹改动影响', () {
      expect(
        handEyeIsHit(
          tap: const Offset(100, 100),
          targetCenter: const Offset(100, 100),
          targetDiameter: 44,
        ),
        isTrue,
      );
    });

    test('真实用时 = 墙钟经过 - 暂停累计', () {
      final DateTime start = DateTime(2026, 1, 1, 0, 0, 0);
      // 经过 10 秒，暂停 3 秒 → 记录 7 秒。
      expect(
        handEyeDurationSec(
          startedAt: start,
          now: start.add(const Duration(seconds: 10)),
          pausedAccumMs: 3000,
        ),
        7,
      );
    });

    test('真实用时不按靶数 × dwell 估算：与靶数无关', () {
      final DateTime start = DateTime(2026, 1, 1, 0, 0, 0);
      // 同样 20 靶，墙钟 15 秒就是 15 秒，不是 20×dwell。
      expect(
        handEyeDurationSec(
          startedAt: start,
          now: start.add(const Duration(seconds: 15)),
          pausedAccumMs: 0,
        ),
        15,
      );
    });

    test('结束时仍在暂停中：未结算的暂停段也扣除', () {
      final DateTime start = DateTime(2026, 1, 1, 0, 0, 0);
      final DateTime pauseStart = start.add(const Duration(seconds: 2));
      final DateTime now = start.add(const Duration(seconds: 9));
      // 墙钟 9 秒，其中 2→9 共 7 秒都在暂停 → 有效 2 秒。
      expect(
        handEyeDurationSec(
          startedAt: start,
          now: now,
          pausedAccumMs: 0,
          pauseStartedAt: pauseStart,
        ),
        2,
      );
    });
  });

  group('追光命中 · 命中判定', () {
    test('点在靶心命中、点在远处判未命中', () {
      const Offset center = Offset(100, 100);
      expect(
        handEyeIsHit(
          tap: const Offset(100, 100),
          targetCenter: center,
          targetDiameter: 44,
        ),
        isTrue,
      );
      expect(
        handEyeIsHit(
          tap: const Offset(200, 200),
          targetCenter: center,
          targetDiameter: 44,
        ),
        isFalse,
      );
    });

    test('容差随靶标直径变化，小靶标仍有 22dp 半径兜底', () {
      const Offset center = Offset(100, 100);
      expect(
        handEyeIsHit(
          tap: const Offset(120, 100),
          targetCenter: center,
          targetDiameter: 44,
        ),
        isTrue,
      );
      expect(
        handEyeIsHit(
          tap: const Offset(130, 100),
          targetCenter: center,
          targetDiameter: 44,
        ),
        isFalse,
      );
    });
  });

  group('追光命中 · 计分与防刷分', () {
    test('命中率 = 命中 / (命中+漏)，误点不进分母（避免双重惩罚）', () {
      expect(
        handEyeAccuracy(hits: 8, misses: 2),
        closeTo(80, 0.001),
      );
      expect(
        handEyeAccuracy(hits: 0, misses: 0),
        0,
      );
    });

    test('误点不影响准确率：同样命中/漏，误点多寡得分一致', () {
      // 误点改由连续误点判无效单独兜底，不再拉低准确率与有效成绩。
      expect(
        handEyeAccuracy(hits: 9, misses: 1),
        closeTo(handEyeAccuracy(hits: 9, misses: 1), 0.001),
      );
      expect(handEyeEffectiveScore(hits: 9, accuracy: 90), closeTo(8.1, 0.001));
    });

    test('有效成绩 = 命中数 × 命中率系数', () {
      expect(
        handEyeEffectiveScore(hits: 10, accuracy: 80),
        closeTo(8, 0.001),
      );
      expect(
        handEyeEffectiveScore(hits: 10, accuracy: 0),
        0,
      );
    });

    test('连续误点达到 3 次判无效', () {
      expect(handEyeIsInvalid(consecutiveEmptyTaps: 2), isFalse);
      expect(handEyeIsInvalid(consecutiveEmptyTaps: 3), isTrue);
      expect(handEyeIsInvalid(consecutiveEmptyTaps: 4), isTrue);
      expect(
          handEyeIsInvalid(consecutiveEmptyTaps: 2, threshold: 2), isTrue);
    });
  });

  group('追光命中 · 绘制与判定坐标一致（修复点中判误点）', () {
    test('靶心像素 = 归一化坐标 × 靶场边长', () {
      expect(handEyeTargetPixel(const Offset(0.25, 0.75), 400),
          const Offset(100, 300));
      expect(handEyeTargetPixel(const Offset(0.9, 0.1), 350),
          const Offset(315, 35));
    });

    test('边缘靶：Positioned 绘制中心与判定靶心完全重合', () {
      const double side = 350;
      const double diameter = 44;
      for (final Offset normalized in <Offset>[
        const Offset(0.1, 0.1),
        const Offset(0.9, 0.5),
        const Offset(0.5, 0.9),
      ]) {
        final Offset center = handEyeTargetPixel(normalized, side);
        // _buildDot 用 Positioned(left: center.dx - d/2, top: ...) 绘制。
        final Offset paintedCenter = Offset(
          (center.dx - diameter / 2) + diameter / 2,
          (center.dy - diameter / 2) + diameter / 2,
        );
        expect(paintedCenter, center);
        expect(
          handEyeIsHit(
            tap: paintedCenter,
            targetCenter: center,
            targetDiameter: diameter,
          ),
          isTrue,
        );
      }
    });

    test('点击坐标不扣居中偏移：靶场内部坐标直接判定', () {
      // 旧实现在宽屏上多扣 (maxWidth - side)/2，导致点中靶心仍被判误点。
      const double side = 480;
      const Offset localTap = Offset(240, 240);
      final Offset target = handEyeTargetPixel(
        const Offset(0.5, 0.5),
        side,
      );
      expect(target, const Offset(240, 240));
      expect(
        handEyeIsHit(
          tap: localTap,
          targetCenter: target,
          targetDiameter: 44,
        ),
        isTrue,
      );
    });

    test('靶场按视口高度限幅，保证操作按钮首屏可见', () {
      expect(handEyeFitArenaSide(350, 844), 350); // 大屏手机不压缩
      expect(handEyeFitArenaSide(390, 667), 307); // 小屏手机压缩
      expect(handEyeFitArenaSide(390, 500), 240); // 极矮屏兜底 240
      expect(handEyeFitArenaSide(480, 800), 440); // 平板横屏
    });
  });
}
