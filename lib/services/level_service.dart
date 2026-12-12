import 'package:shared_preferences/shared_preferences.dart';

/// 速读级别体系：速读类训练共用一个级别（L1–L6）。
///
/// 规则：
/// - 水平测试理解率 ≥60% 计为一次有效成绩；
/// - 当前级别累计 3 次有效成绩自动升一级，封顶 L6；
/// - 级别决定各速读练习的参数：阅读速度（字/分）与引导块长度（字）。
class SpeedLevelService {
  SpeedLevelService._();

  static const int maxLevel = 6;
  static const String _levelKey = 'speed_level';
  static const String _passKey = 'speed_level_pass';

  /// 各级别的目标阅读速度（字/分）。
  static const List<int> _cpm = <int>[300, 400, 600, 800, 1200, 1500];

  /// 各级别的引导块长度（字）。
  static const List<int> _blockLen = <int>[3, 4, 5, 6, 8, 10];

  /// 读取当前级别（1 起）。
  static Future<int> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return (prefs.getInt(_levelKey) ?? 1).clamp(1, maxLevel);
  }

  /// 读取当前级别已累计的有效测试次数。
  static Future<int> loadPassCount() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_passKey) ?? 0;
  }

  /// 记录一次有效测试。返回 (级别, 是否升级)。
  static Future<SpeedLevelResult> recordValidTest() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final int level = (prefs.getInt(_levelKey) ?? 1).clamp(1, maxLevel);
    if (level >= maxLevel) {
      return const SpeedLevelResult(level: maxLevel, promoted: false);
    }
    final int count = (prefs.getInt(_passKey) ?? 0) + 1;
    if (count >= 3) {
      await prefs.setInt(_levelKey, level + 1);
      await prefs.setInt(_passKey, 0);
      return SpeedLevelResult(level: level + 1, promoted: true);
    }
    await prefs.setInt(_passKey, count);
    return SpeedLevelResult(level: level, promoted: false);
  }

  /// 初始测评设定级别（M-09），同时清零升级进度。
  static Future<void> setLevel(int level) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_levelKey, level.clamp(1, maxLevel));
    await prefs.setInt(_passKey, 0);
  }

  /// 指定级别的目标阅读速度（字/分）。
  static int cpmOf(int level) =>
      _cpm[(level - 1).clamp(0, _cpm.length - 1)];

  /// 指定级别的引导块长度（字）。
  static int blockLenOf(int level) =>
      _blockLen[(level - 1).clamp(0, _blockLen.length - 1)];

  /// 闪示类练习的展示时长（毫秒）：级别越高越短。
  static int flashMsOf(int level) {
    const List<int> durations = <int>[500, 450, 400, 350, 300, 250];
    return durations[(level - 1).clamp(0, durations.length - 1)];
  }
}

/// recordValidTest 的返回值。
class SpeedLevelResult {
  const SpeedLevelResult({required this.level, required this.promoted});

  final int level;
  final bool promoted;
}
