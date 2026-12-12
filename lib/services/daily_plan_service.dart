import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/exercises.dart';
import '../models/exercise.dart';
import '../storage/result_store.dart';

/// 每日训练计划（M-08）：每天从 6 类里抽 3 项。
///
/// 规则：
/// - 速读 1 项 + 脑力/记忆 1 项 + 专注/动态视力 1 项；
/// - 同类内按"弱项优先"排序：无成绩 > 训练次数少 > 有成绩，
///   再结合日期轮换（避免每天都出同一项）；
/// - 当天计划用日期字符串缓存，跨天自动重新生成；
/// - 完成状态与连续天数一起持久化。
class DailyPlanService {
  DailyPlanService._();

  static const String _dateKey = 'daily_plan_date';
  static const String _idsKey = 'daily_plan_ids';
  static const String _doneKey = 'daily_plan_done';
  static const String _streakKey = 'daily_plan_streak';
  static const String _lastDoneKey = 'daily_plan_last_done';

  static String _todayKey() {
    final DateTime now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  /// 读取今日计划，若跨天则重新生成。
  static Future<DailyPlan> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String today = _todayKey();
    if (prefs.getString(_dateKey) == today) {
      final List<String> ids =
          (jsonDecode(prefs.getString(_idsKey) ?? '[]') as List<dynamic>)
              .cast<String>();
      final List<String> done =
          (jsonDecode(prefs.getString(_doneKey) ?? '[]') as List<dynamic>)
              .cast<String>();
      if (ids.length == 3) {
        return DailyPlan(
          ids: ids,
          doneIds: done,
          streak: prefs.getInt(_streakKey) ?? 0,
        );
      }
    }

    final List<String> ids = await _generate();
    await prefs.setString(_dateKey, today);
    await prefs.setString(_idsKey, jsonEncode(ids));
    await prefs.setString(_doneKey, '[]');
    return DailyPlan(
      ids: ids,
      doneIds: const <String>[],
      streak: prefs.getInt(_streakKey) ?? 0,
    );
  }

  /// 三项各归一类：速读 / 脑力或记忆 / 专注或动态视力。
  static Future<List<String>> _generate() async {
    final int daySeed = DateTime.now().day;
    final ResultStore store = ResultStore.instance;
    final List<String> result = <String>[];

    for (final List<String> group in <List<String>>[
      <String>['speed'],
      <String>['brain', 'memory'],
      <String>['focus', 'vision'],
    ]) {
      final List<Exercise> pool = trainingCategories
          .where((TrainingCategory c) => group.contains(c.id) && c.available)
          .expand((TrainingCategory c) => c.exercises)
          .toList();

      // 弱项优先：无成绩的训练排前面；再按日期轮换打散。
      final List<Exercise> sorted = <Exercise>[...pool];
      final List<int> sessions = await Future.wait(
        sorted.map<Future<int>>((Exercise e) => store.sessionsOf(e.id)),
      );
      final List<int> order = List<int>.generate(sorted.length, (int i) => i)
        ..sort((int a, int b) {
          final int cmp = sessions[a].compareTo(sessions[b]);
          if (cmp != 0) return cmp;
          return ((a * 7 + daySeed) % sorted.length)
              .compareTo((b * 7 + daySeed) % sorted.length);
        });
      // 从最弱的 1/3 里按日期轮换挑一个，兼顾"弱项优先 + 不重样"。
      final int slice = (order.length / 3).ceil().clamp(1, order.length);
      final int pick = order[daySeed % slice];
      result.add(sorted[pick].id);
    }
    return result;
  }

  /// 标记某项完成，返回更新后的计划（含连续天数）。
  static Future<DailyPlan> markDone(String exerciseId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final DailyPlan plan = await load();
    final Set<String> done = plan.doneIds.toSet();
    done.add(exerciseId);
    await prefs.setString(_doneKey, jsonEncode(done.toList()));

    // 连续天数：三项全做完才计一天。
    int streak = plan.streak;
    if (done.containsAll(plan.ids)) {
      final String? last = prefs.getString(_lastDoneKey);
      if (last != _todayKey()) {
        final DateTime yesterday =
            DateTime.now().subtract(const Duration(days: 1));
        final String yKey =
            '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';
        streak = last == yKey ? streak + 1 : 1;
        await prefs.setInt(_streakKey, streak);
        await prefs.setString(_lastDoneKey, _todayKey());
      }
    }
    return DailyPlan(ids: plan.ids, doneIds: done.toList(), streak: streak);
  }

  /// 供训练页完成后调用：若该项在今日计划里则打勾。
  static Future<void> recordIfInPlan(String exerciseId) async {
    final DailyPlan plan = await load();
    if (plan.ids.contains(exerciseId) && !plan.doneIds.contains(exerciseId)) {
      await markDone(exerciseId);
    }
  }
}

class DailyPlan {
  const DailyPlan({
    required this.ids,
    required this.doneIds,
    required this.streak,
  });

  final List<String> ids;
  final List<String> doneIds;
  final int streak;

  bool isDone(String id) => doneIds.contains(id);

  int get completedCount => doneIds.where(ids.contains).length;
}
