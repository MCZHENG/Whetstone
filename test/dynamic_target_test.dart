import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/pages/vision/dynamic_target_page.dart';

void main() {
  group('动态视标 · 去伪难度（双维度均生效）', () {
    test('速度档真实改变全程时长：慢 > 中 > 快', () {
      final int slow = dynamicTargetTotalMs(0);
      final int mid = dynamicTargetTotalMs(1);
      final int fast = dynamicTargetTotalMs(2);
      expect(slow, greaterThan(mid));
      expect(mid, greaterThan(fast));
    });

    test('闪现档只影响可见窗口，不改全程时长', () {
      // 全程时长是速度档的纯函数，与闪现档彻底解耦。
      final int t = dynamicTargetTotalMs(1);
      expect(t, greaterThan(0));
      expect(dynamicTargetVisibleWindow(0.28).end -
              dynamicTargetVisibleWindow(0.28).start,
          closeTo(0.28, 0.001));
    });

    test('闪现可见窗口居中，且随占比变宽', () {
      final ({double start, double end}) short =
          dynamicTargetVisibleWindow(0.28);
      final ({double start, double end}) long =
          dynamicTargetVisibleWindow(0.72);
      expect(short.start, closeTo(0.36, 0.001));
      expect(short.end, closeTo(0.64, 0.001));
      expect(long.start, lessThan(short.start));
      expect(long.end, greaterThan(short.end));
      // 窗口恒在 0..1 内。
      final ({double start, double end}) clamped =
          dynamicTargetVisibleWindow(1.5);
      expect(clamped.start, greaterThanOrEqualTo(0.0));
      expect(clamped.end, lessThanOrEqualTo(1.0));
    });

    test('越界的速度档被钳制，不会抛异常', () {
      expect(dynamicTargetTotalMs(-1), dynamicTargetTotalMs(0));
      expect(dynamicTargetTotalMs(99), dynamicTargetTotalMs(2));
    });
  });
}
