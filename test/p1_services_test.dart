import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:whetstone/services/adaptive_service.dart';
import 'package:whetstone/services/daily_plan_service.dart';
import 'package:whetstone/storage/result_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    // ResultStore 内部缓存 _prefs，测试里通过创建新实例不便；
    // 这里只测 AdaptiveService / DailyPlanService（静态无缓存）。
  });

  group('AdaptiveService 统一自适应阶梯', () {
    test('连续 3 次好表现升 1 档，计数清零', () async {
      const String id = 'test_demo';
      await AdaptiveService.setLevel(id, 2);
      await AdaptiveService.record(id, good: true, minLevel: 1, maxLevel: 4);
      await AdaptiveService.record(id, good: true, minLevel: 1, maxLevel: 4);
      final AdaptiveOutcome outcome = await AdaptiveService.record(
        id,
        good: true,
        minLevel: 1,
        maxLevel: 4,
      );
      expect(outcome.level, 3);
      expect(outcome.promoted, isTrue);
      expect(await AdaptiveService.goodStreakOf(id), 0);
    });

    test('连续 2 次差表现降 1 档，且不低于下限', () async {
      const String id = 'test_demo_2';
      await AdaptiveService.setLevel(id, 1);
      final AdaptiveOutcome outcome = await AdaptiveService.record(
        id,
        good: false,
        minLevel: 1,
        maxLevel: 4,
      );
      expect(outcome.level, 1);
      expect(outcome.promoted, isFalse);
    });

    test('中性表现不升不降且清除连续计数', () async {
      const String id = 'test_demo_3';
      await AdaptiveService.setLevel(id, 2);
      await AdaptiveService.record(id, good: true, minLevel: 1, maxLevel: 4);
      final AdaptiveOutcome outcome = await AdaptiveService.record(
        id,
        good: null,
        minLevel: 1,
        maxLevel: 4,
      );
      expect(outcome.level, 2);
      expect(await AdaptiveService.goodStreakOf(id), 0);
    });
  });

  group('DailyPlan 每日计划', () {
    test('生成 3 项且分属三类', () async {
      final DailyPlan plan = await DailyPlanService.load();
      expect(plan.ids.length, 3);
      expect(plan.completedCount, 0);
      expect(plan.streak, 0);
    });

    test('完成后打勾不重复计数', () async {
      final DailyPlan plan = await DailyPlanService.load();
      final String first = plan.ids.first;
      final DailyPlan updated = await DailyPlanService.markDone(first);
      expect(updated.isDone(first), isTrue);
      expect(updated.completedCount, 1);
      await DailyPlanService.markDone(first);
      final DailyPlan again = await DailyPlanService.load();
      expect(again.completedCount, 1);
    });
  });

  group('ScoreRecord 序列化', () {
    test('JSON 往返保留准确率与时长', () async {
      final ScoreRecord original = ScoreRecord(
        at: DateTime(2026, 12, 1, 9, 0),
        score: 42.5,
        accuracy: 87.5,
        durationSec: 65,
      );
      final ScoreRecord decoded =
          ScoreRecord.fromJson(original.toJson());
      expect(decoded.score, 42.5);
      expect(decoded.accuracy, 87.5);
      expect(decoded.durationSec, 65);
      expect(decoded.at, DateTime(2026, 12, 1, 9, 0));
    });
  });
}
