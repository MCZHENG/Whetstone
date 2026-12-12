import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/exercise.dart';

/// 一条成绩历史记录。
class ScoreRecord {
  ScoreRecord({
    required this.at,
    required this.score,
    this.accuracy,
    this.durationSec,
  });

  final DateTime at;
  final double score;
  final double? accuracy; // 准确率百分比，未记录则为 null
  final int? durationSec; // 本次训练时长（秒）

  Map<String, dynamic> toJson() => <String, dynamic>{
        'at': at.millisecondsSinceEpoch,
        'score': score,
        'accuracy': accuracy,
        'duration': durationSec,
      };

  factory ScoreRecord.fromJson(Map<String, dynamic> json) => ScoreRecord(
        at: DateTime.fromMillisecondsSinceEpoch(json['at'] as int),
        score: (json['score'] as num).toDouble(),
        accuracy: json['accuracy'] == null
            ? null
            : (json['accuracy'] as num).toDouble(),
        durationSec: json['duration'] == null ? null : json['duration'] as int,
      );
}

/// 本地成绩持久化：最佳成绩 / 训练次数 / 历史明细 / 累计时长。
///
/// 兼容旧版本：只有 best_ / sessions_ 数据的用户，首次读取历史时
/// 会把旧最佳成绩作为一条历史记录补进去（迁移在 [_historyKey] 读取时完成）。
class ResultStore {
  ResultStore._();

  static final ResultStore instance = ResultStore._();

  /// 历史最多保留条数（每项），防止 SharedPreferences 无限膨胀。
  static const int maxHistoryPerExercise = 200;

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _store async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  String _historyKey(String exerciseId) => 'history_$exerciseId';

  Future<double?> bestOf(String exerciseId) async {
    return (await _store).getDouble('best_$exerciseId');
  }

  Future<int> sessionsOf(String exerciseId) async {
    return (await _store).getInt('sessions_$exerciseId') ?? 0;
  }

  Future<int> get totalSessions async {
    return (await _store).getInt('total_sessions') ?? 0;
  }

  /// 累计训练时长（秒）。
  Future<int> get totalDurationSec async {
    return (await _store).getInt('total_duration') ?? 0;
  }

  /// 记录一次训练（简化版，无准确率/时长）。返回是否刷新最佳。
  Future<bool> record(Exercise exercise, double score) =>
      recordDetail(exercise, score);

  /// 记录一次训练明细：写历史、最佳、次数、累计时长。
  /// [accuracy] 为准确率百分比，[durationSec] 为本次训练秒数。
  /// 返回是否刷新了最佳成绩。
  Future<bool> recordDetail(
    Exercise exercise,
    double score, {
    double? accuracy,
    int? durationSec,
  }) async {
    final SharedPreferences prefs = await _store;
    final String id = exercise.id;
    final double? old = prefs.getDouble('best_$id');

    final bool improved = old == null ||
        (exercise.scoreDirection == ScoreDirection.higherIsBetter
            ? score > old
            : score < old);

    if (improved) {
      await prefs.setDouble('best_$id', score);
    }

    final int ownSessions = (prefs.getInt('sessions_$id') ?? 0) + 1;
    final int total = (prefs.getInt('total_sessions') ?? 0) + 1;

    await prefs.setInt('sessions_$id', ownSessions);
    await prefs.setInt('total_sessions', total);

    // 历史明细
    final String key = _historyKey(id);
    final List<ScoreRecord> history = await historyOf(id);
    history.add(
      ScoreRecord(
        at: DateTime.now(),
        score: score,
        accuracy: accuracy,
        durationSec: durationSec,
      ),
    );
    if (history.length > maxHistoryPerExercise) {
      history.removeRange(0, history.length - maxHistoryPerExercise);
    }
    await prefs.setString(
      key,
      jsonEncode(history.map((ScoreRecord r) => r.toJson()).toList()),
    );

    // 累计时长
    if (durationSec != null && durationSec > 0) {
      final int totalDuration =
          (prefs.getInt('total_duration') ?? 0) + durationSec;
      await prefs.setInt('total_duration', totalDuration);
    }

    return improved;
  }

  /// 读取某项练习的历史记录（从新到旧）。
  /// 旧数据迁移：若无历史但有 best，则补一条"迁移"记录。
  Future<List<ScoreRecord>> historyOf(String exerciseId) async {
    final SharedPreferences prefs = await _store;
    final String? raw = prefs.getString(_historyKey(exerciseId));
    if (raw != null && raw.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
        return decoded
            .map<ScoreRecord>(
                (dynamic e) => ScoreRecord.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((ScoreRecord a, ScoreRecord b) => b.at.compareTo(a.at));
      } catch (_) {
        // 数据损坏：忽略，走下面的迁移分支重建。
      }
    }
    final double? oldBest = prefs.getDouble('best_$exerciseId');
    if (oldBest == null) return <ScoreRecord>[];
    final List<ScoreRecord> migrated = <ScoreRecord>[
      ScoreRecord(
        at: DateTime.now().subtract(const Duration(days: 30)),
        score: oldBest,
      ),
    ];
    await prefs.setString(
      _historyKey(exerciseId),
      jsonEncode(migrated.map((ScoreRecord r) => r.toJson()).toList()),
    );
    return migrated;
  }

  /// 读取全部练习的历史（合并后按时间从新到旧）。
  Future<List<ScoreRecord>> allHistory(List<String> exerciseIds) async {
    final List<ScoreRecord> all = <ScoreRecord>[];
    for (final String id in exerciseIds) {
      all.addAll(await historyOf(id));
    }
    all.sort((ScoreRecord a, ScoreRecord b) => b.at.compareTo(a.at));
    return all;
  }

  /// 最近 [days] 天内某项练习的记录（从新到旧）。
  Future<List<ScoreRecord>> recentOf(String exerciseId, int days) async {
    final DateTime cutoff = DateTime.now().subtract(Duration(days: days));
    return (await historyOf(exerciseId))
        .where((ScoreRecord r) => r.at.isAfter(cutoff))
        .toList();
  }

  /// 统计某段时间内的训练次数（用于连续天数等）。
  Future<int> sessionsSince(DateTime since) async {
    final SharedPreferences prefs = await _store;
    final int? stamp = prefs.getInt('active_since');
    if (stamp == null || DateTime.fromMillisecondsSinceEpoch(stamp).isBefore(since)) {
      return 0;
    }
    return prefs.getInt('total_sessions') ?? 0;
  }

  /// 记录今天有训练（每日计划连续天数用）。
  Future<void> markActiveToday() async {
    final SharedPreferences prefs = await _store;
    await prefs.setInt('active_since', DateTime.now().millisecondsSinceEpoch);
  }
}
