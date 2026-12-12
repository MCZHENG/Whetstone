import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 主观快评：努力度 / 专注度 / 愉悦度，均 1–5。
/// 客观成绩无法区分「全对但太易」与「全对且吃力」，回收这三项后
/// 自适应才能识别「太无聊 / 太吃力」，不再是半盲的。
class SubjectiveFeedback {
  const SubjectiveFeedback({
    required this.effort,
    required this.focus,
    required this.enjoyment,
  });

  final int effort; // 1 很轻松 → 5 很吃力
  final int focus; // 1 走神 → 5 很投入
  final int enjoyment; // 1 枯燥 → 5 有趣

  Map<String, dynamic> toJson() => <String, dynamic>{
        'at': DateTime.now().millisecondsSinceEpoch,
        'effort': effort,
        'focus': focus,
        'enjoyment': enjoyment,
      };

  factory SubjectiveFeedback.fromJson(Map<String, dynamic> json) =>
      SubjectiveFeedback(
        effort: (json['effort'] as num?)?.toInt() ?? 3,
        focus: (json['focus'] as num?)?.toInt() ?? 3,
        enjoyment: (json['enjoyment'] as num?)?.toInt() ?? 3,
      );
}

/// 把任意整数钳制到 1–5，防止 UI 异常值写入。
int clampRating(int value) => value < 1 ? 1 : (value > 5 ? 5 : value);

/// 是否「太易」：轻松（≤2）且准确率高（≥85）——提示可升档。
bool isTooEasy({
  required int effort,
  required double? accuracy,
}) =>
    effort <= 2 && (accuracy == null || accuracy >= 85);

/// 是否「太吃力」：吃力（≥4）且准确率偏低（<70）——提示先稳住。
bool isTooHard({
  required int effort,
  required double? accuracy,
}) =>
    effort >= 4 && (accuracy == null || accuracy < 70);

/// 讲评：本项练习主要锻炼的认知功能。按训练 id 精确映射，
/// 让结果页从「一堆数字」变成「练了什么 + 怎么改」。
const Map<String, String> coachingFunctionLabels = <String, String>{
  // 速读 / 视觉广度
  'eye_tracking': '眼动与文字追踪',
  'fixed_gaze': '注视稳定与注意聚焦',
  'schulte': '视觉搜索与注意广度',
  'text_schulte': '文字搜索与阅读广度',
  'span_flash': '瞬时视觉广度',
  'no_regression': '抑制回视与线性阅读',
  'span_expand': '视幅扩展',
  'span_widen': '视幅外扩',
  'speed_practice': '速读吞吐',
  'level_test': '阅读速度测评',
  'anti_sub': '抑制默读',
  'holistic': '整体感知与组块阅读',
  // 专注 / 抑制
  'breathing': '呼吸调节与静息注意',
  'pomodoro': '持续注意与节律',
  'visual_search': '选择性注意',
  'stroop': '抑制控制与注意冲突',
  // 瞬时记忆
  'flash_matrix': '瞬时视觉记忆',
  'digit_span': '数字广度与工作记忆',
  'nback': '工作记忆更新',
  'chunking': '组块 encoding 与记忆容量',
  // 记忆
  'active_recall': '主动回忆与提取练习',
  'pair_assoc': '联想配对与联结记忆',
  'palace': '位置记忆与情景编码',
  // 视觉
  'smooth_pursuit': '平滑追踪眼动',
  'saccade': '眼跳与扫视',
  'dynamic_target': '动态视力',
  'vor': '前庭-眼反射稳定',
  // 脑力 / 执行功能
  'reaction': '简单反应速度',
  'math': '心算与工作记忆',
  'tap': '动作速度与执行',
  'task_switch': '任务切换成本',
  'rotation': '心理旋转与空间推理',
  'finger_seq': '手指序列学习',
  'alternation': '双侧整合与交替控制',
  'hand_eye': '视觉-运动整合与手眼协调',
  'logic': '约束推理与交叉排除',
  'comprehension_test': '阅读理解测评',
};

/// 取某项训练的功能标注；未登记的 id 回退到通用描述。
String coachingFunctionLabel(String exerciseId) =>
    coachingFunctionLabels[exerciseId] ?? '专注与认知训练';

/// 讲评：结合准确率、是否破纪录、主观快评，给出「一个」可执行的改进点。
String coachingTip({
  required bool improved,
  double? accuracy,
  SubjectiveFeedback? feedback,
}) {
  if (feedback != null && isTooHard(effort: feedback.effort, accuracy: accuracy)) {
    return '这一档偏吃力，先稳在当前档，把准确率练扎实再提速';
  }
  if (feedback != null && isTooEasy(effort: feedback.effort, accuracy: accuracy)) {
    return '做得轻松又准，可以升一档挑战';
  }
  if (accuracy != null && accuracy >= 90) {
    return '准确率很稳，下一步试着提速';
  }
  if (accuracy != null && accuracy < 60) {
    return '先把准确率提到 60% 以上，再追求速度';
  }
  if (improved) return '刷新了个人最佳，保持这个节奏';
  return '再练一轮，让成绩更稳定';
}

/// 主观快评的本地持久化：按练习分别存，每项最近 [maxPerExercise] 条。
class FeedbackService {
  FeedbackService._();

  static final FeedbackService instance = FeedbackService._();

  static const int maxPerExercise = 100;

  String _key(String exerciseId) => 'feedback_$exerciseId';

  Future<void> record(
    String exerciseId,
    SubjectiveFeedback feedback, {
    DateTime? at,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String key = _key(exerciseId);
    final List<dynamic> raw =
        prefs.containsKey(key) ? jsonDecode(prefs.getString(key)!) as List<dynamic> : <dynamic>[];
    final Map<String, dynamic> item = feedback.toJson();
    if (at != null) item['at'] = at.millisecondsSinceEpoch;
    final List<dynamic> next = <dynamic>[item, ...raw];
    if (next.length > maxPerExercise) {
      next.removeRange(maxPerExercise, next.length);
    }
    await prefs.setString(key, jsonEncode(next));
  }

  Future<List<SubjectiveFeedback>> historyOf(String exerciseId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_key(exerciseId));
    if (raw == null || raw.isEmpty) return <SubjectiveFeedback>[];
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map<SubjectiveFeedback>(
              (dynamic e) => SubjectiveFeedback.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return <SubjectiveFeedback>[];
    }
  }

  Future<SubjectiveFeedback?> latestOf(String exerciseId) async {
    final List<SubjectiveFeedback> history = await historyOf(exerciseId);
    return history.isEmpty ? null : history.first;
  }

  /// 最近一次快评是否显示「太易」信号，供自适应层参考（本版仅记录，不自动改档）。
  Future<bool> lastWasTooEasy(String exerciseId, {double? accuracy}) async {
    final SubjectiveFeedback? latest = await latestOf(exerciseId);
    if (latest == null) return false;
    return isTooEasy(effort: latest.effort, accuracy: accuracy);
  }
}
