import 'package:shared_preferences/shared_preferences.dart';

/// 统一自适应阶梯（M-06）：
/// - 连续 3 次表现好 → 升 1 档
/// - 连续 2 次表现差 → 降 1 档
/// - 升/降后计数清零；档位钳制在 [minLevel, maxLevel]
///
/// 每项练习独立存储，键名 adaptive_<exerciseId>。
/// 用 SharedPreferences 存 3 个 int（level / good / bad），不用 JSON，读写更快。
class AdaptiveService {
  AdaptiveService._();

  static const int promoteAfter = 3;
  static const int demoteAfter = 2;

  static String _key(String id, String field) => 'adaptive_${id}_$field';

  /// 读取当前档位（1 起），若从未设置则返回 [defaultLevel]。
  static Future<int> loadLevel(
    String exerciseId, {
    required int minLevel,
    required int maxLevel,
    int? defaultLevel,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final int level = prefs.getInt(_key(exerciseId, 'level')) ??
        defaultLevel ?? minLevel;
    return level.clamp(minLevel, maxLevel);
  }

  /// 读取"距下一档还差几次好表现"（用于结果页提示）。
  static Future<int> goodStreakOf(String exerciseId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_key(exerciseId, 'good')) ?? 0;
  }

  /// 记录一次表现，返回最新状态。
  /// [good] 为 null 表示"中性表现"：两边计数清零，不升不降。
  static Future<AdaptiveOutcome> record(
    String exerciseId, {
    required bool? good,
    required int minLevel,
    required int maxLevel,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    int level = (prefs.getInt(_key(exerciseId, 'level')) ?? minLevel)
        .clamp(minLevel, maxLevel);
    int goodStreak = prefs.getInt(_key(exerciseId, 'good')) ?? 0;
    int badStreak = prefs.getInt(_key(exerciseId, 'bad')) ?? 0;

    String hint;
    bool promoted = false;
    bool demoted = false;
    if (good == null) {
      goodStreak = 0;
      badStreak = 0;
      hint = '表现平稳，继续跟住节奏';
    } else if (good) {
      goodStreak++;
      badStreak = 0;
      if (goodStreak >= promoteAfter && level < maxLevel) {
        level++;
        goodStreak = 0;
        promoted = true;
        hint = '连续 $promoteAfter 次达标 · 升到第 $level 档';
      } else if (level >= maxLevel) {
        goodStreak = 0;
        hint = '已在最高档，保持住';
      } else {
        hint = '距升级还差 ${promoteAfter - goodStreak} 次';
      }
    } else {
      badStreak++;
      goodStreak = 0;
      if (badStreak >= demoteAfter && level > minLevel) {
        level--;
        badStreak = 0;
        demoted = true;
        hint = '连续 $demoteAfter 次吃力 · 降到第 $level 档，别急';
      } else if (level <= minLevel) {
        badStreak = 0;
        hint = '已在入门档，先把这一档练稳';
      } else {
        hint = '距降档还差 ${demoteAfter - badStreak} 次吃力';
      }
    }

    await prefs.setInt(_key(exerciseId, 'level'), level);
    await prefs.setInt(_key(exerciseId, 'good'), goodStreak);
    await prefs.setInt(_key(exerciseId, 'bad'), badStreak);

    return AdaptiveOutcome(
      level: level,
      promoted: promoted,
      demoted: demoted,
      hint: hint,
    );
  }

  /// 手动选档后同步写入（用户覆盖自适应时调用）。
  static Future<void> setLevel(String exerciseId, int level) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key(exerciseId, 'level'), level);
    await prefs.setInt(_key(exerciseId, 'good'), 0);
    await prefs.setInt(_key(exerciseId, 'bad'), 0);
  }
}

class AdaptiveOutcome {
  const AdaptiveOutcome({
    required this.level,
    required this.promoted,
    required this.demoted,
    required this.hint,
  });

  final int level;
  final bool promoted;
  final bool demoted;
  final String hint;
}
