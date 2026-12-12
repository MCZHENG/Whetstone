import 'dart:async';

import 'package:flutter/material.dart';

import '../data/exercises.dart';
import '../models/exercise.dart';
import '../services/daily_plan_service.dart';
import '../services/feedback_service.dart';
import '../services/sound_service.dart';
import '../storage/result_store.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';

/// 所有训练页统一提交成绩：写入本地、弹结果层。
/// [onRetry] 由调用方负责重置自己的训练状态。
///
/// M-07 双指标：传入 [accuracy]（0~100）与可选 [durationSec] 后，
/// 结果页自动展示"有效成绩 = 速度 × 准确率"，并用有效成绩写入最佳：
/// - 计数类（越高越好）：有效 = 原始 × 准确率
/// - 计时类（越低越好）：有效 = 原始 ÷ 准确率（错得越多等价于用时越长）
/// [minAccuracy] 为准确率门限，低于门限时本次不计入最佳（默认 0 不过滤）。
/// [countBest] 为显式的「本次是否计入最佳」开关（默认 true）：用于「连续误点判无效」
/// 这类与准确率门限无关的场景，避免用 minAccuracy=100 这类魔法值 hack。
Future<void> submitTrainingResult(
  BuildContext context, {
  required String exerciseId,
  required double score,
  required String title,
  required String scoreText,
  required List<String> details,
  required VoidCallback onRetry,
  double? accuracy,
  int? durationSec,
  double minAccuracy = 0,
  bool countBest = true,
}) async {
  final Exercise? exercise = findExercise(exerciseId);
  if (exercise == null) return;

  // 所有训练共用一声完成提示；追光这类页面内的即时反馈不在此重复播。
  unawaited(SoundService.play(SoundKind.finish));

  double effective = score;
  bool gatePassed = true;
  if (accuracy != null) {
    final double ratio = accuracy.clamp(0.0, 100.0) / 100.0;
    effective = exercise.scoreDirection == ScoreDirection.higherIsBetter
        ? score * ratio
        : (ratio > 0 ? score / ratio : score * 10);
    gatePassed = accuracy >= minAccuracy && countBest;
  }

  // 记录前先取上一次成绩，用于结果页「较上次」对比。
  final List<ScoreRecord> historyBefore =
      await ResultStore.instance.historyOf(exerciseId);
  final double? previous =
      historyBefore.isEmpty ? null : historyBefore.first.score;

  final bool improved = gatePassed
      ? await ResultStore.instance.recordDetail(
          exercise,
          effective,
          accuracy: accuracy,
          durationSec: durationSec,
        )
      : false;
  await ResultStore.instance.markActiveToday();
  await DailyPlanService.recordIfInPlan(exerciseId);
  final double? best = await ResultStore.instance.bestOf(exerciseId);
  if (!context.mounted) return;

  final List<String> enriched = <String>[...details];
  if (accuracy != null) {
    enriched.add('准确率 ${accuracy.round()}% · 有效成绩 ${exercise.formatScore(effective)}');
    if (!countBest) {
      enriched.add('本轮判定无效，不计入最佳');
    } else if (accuracy < minAccuracy) {
      enriched.add('准确率低于 ${minAccuracy.round()}%，本次不计入最佳');
    }
  }
  // 讲评颗粒度：告诉用户「练了哪个功能 + 一条可执行改进点」，而非只堆数字。
  final String functionLabel = coachingFunctionLabel(exerciseId);
  final String baselineTip = coachingTip(improved: improved, accuracy: accuracy);
  enriched.add('本项锻炼：$functionLabel');

  // 下一步建议：同类里的另一个练习，鼓励横向迁移。
  Exercise? nextExercise;
  for (final TrainingCategory category in trainingCategories) {
    final int idx =
        category.exercises.indexWhere((Exercise e) => e.id == exerciseId);
    if (idx < 0) continue;
    if (category.exercises.length > 1) {
      nextExercise = category.exercises[(idx + 1) % category.exercises.length];
    }
    break;
  }

  await ResultSheet.show(
    context,
    title: title,
    scoreText: scoreText,
    details: enriched,
    bestText: '历史最佳：${exercise.formatScore(best ?? effective)}',
    improved: improved,
    color: exercise.color,
    previousScore: previous,
    currentScore: effective,
    scoreDirection: exercise.scoreDirection,
    scoreUnit: exercise.scoreUnit,
    suggestionLabel: nextExercise?.title,
    suggestionRoute: nextExercise?.route,
    exerciseId: exerciseId,
    accuracy: accuracy,
    baselineTip: baselineTip,
    onRetry: onRetry,
    showDifficultyButton:
        difficultyConfigurableExercises.contains(exerciseId),
  );
}

/// 档位选择器（慢/中/快 等），返回被选中的下标。
class LevelSelector extends StatelessWidget {
  LevelSelector({
    super.key,
    required this.labels,
    required this.selected,
    required this.color,
    required this.onChanged,
  });

  final List<String> labels;
  final int selected;
  final Color color;
  final ValueChanged<int> onChanged;

  static const double _fontSize = 13;

  /// 估算单个标签单行渲染所需的宽度（含系统字体缩放）。
  double _labelWidth(BuildContext context, String label) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(fontSize: _fontSize, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final double scale =
        MediaQuery.textScalerOf(context).scale(_fontSize) / _fontSize;
    return tp.width * scale;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // 容器左右各 4 的内边距。
        final double avail = constraints.maxWidth - 8;
        // 每格还要留左右各 5 的呼吸空间，放不下就折行，避免「左右扫 / 视」。
        final double each = labels.isEmpty ? avail : avail / labels.length;
        double maxLabel = 0;
        for (final String l in labels) {
          final double w = _labelWidth(context, l);
          if (w > maxLabel) maxLabel = w;
        }
        final bool needWrap = labels.length > 3 && maxLabel + 10 > each;

        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppTheme.divider,
            borderRadius: BorderRadius.circular(14),
          ),
          child: needWrap ? _buildGrid(avail) : _buildRow(),
        );
      },
    );
  }

  /// 等分单行（原有视觉，短标签 / 少量选项时使用）。
  Widget _buildRow() {
    return Row(
      children: labels.asMap().entries.map<Widget>((MapEntry<int, String> e) {
        return Expanded(child: _chip(e.key, e.value));
      }).toList(),
    );
  }

  /// 折行网格：长标签、窄屏时按列等宽铺成多行，每格文字强制单行不拆字。
  Widget _buildGrid(double avail) {
    const double spacing = 4;
    final int cols = labels.length <= 4 ? 2 : 3;
    final double chipW = (avail - spacing * (cols - 1)) / cols;
    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      children: labels.asMap().entries.map<Widget>((MapEntry<int, String> e) {
        return SizedBox(width: chipW, child: _chip(e.key, e.value));
      }).toList(),
    );
  }

  Widget _chip(int index, String label) {
    final bool active = index == selected;
    return GestureDetector(
      onTap: () => onChanged(index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
        decoration: BoxDecoration(
          color: active ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: _fontSize,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : AppTheme.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 训练页顶部统一的说明卡片。
class TrainingIntro extends StatelessWidget {
  TrainingIntro({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.tint(color),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 小号成绩徽章，首页卡片与结果页复用。
class ScoreBadge extends StatelessWidget {
  ScoreBadge({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.tint(color),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$label $value',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// 统一的主操作按钮。
class ActionButton extends StatelessWidget {
  ActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: Size(double.infinity, 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      icon: Icon(icon, size: 20),
      label: Text(
        label,
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// 连续计时 / 动画类训练的进行中控制条：暂停 / 继续 / 结束。
/// 接入约定：各页持有 `bool _paused`；Timer 回调开头 `if (_paused) return;`
/// 即可冻结计时；AnimationController 用 stop()/forward()；Stopwatch 用 stop()/start()。
class TrainingControls extends StatelessWidget {
  const TrainingControls({
    super.key,
    required this.paused,
    required this.color,
    required this.onTogglePause,
    required this.onStop,
    this.stopLabel = '结束并查看成绩',
  });

  final bool paused;
  final Color color;
  final VoidCallback onTogglePause;
  final VoidCallback onStop;
  final String stopLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onTogglePause,
            icon: Icon(
              paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              size: 18,
            ),
            label: Text(paused ? '继续' : '暂停'),
            style: OutlinedButton.styleFrom(
              foregroundColor: color,
              minimumSize: const Size(0, 50),
              side: BorderSide(color: color.withValues(alpha: 0.5)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            onPressed: onStop,
            icon: const Icon(Icons.stop_rounded, size: 18),
            label: Text(stopLabel),
            style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 答题按钮语义：肯定=绿 / 否定=红 / 中性=主题描边。
enum AnswerKind { positive, negative, neutral }

/// 训练中统一的两选一/多选答题按钮，保证对=绿、错=红的全局语义一致。
class AnswerButton extends StatelessWidget {
  const AnswerButton({
    super.key,
    required this.label,
    required this.kind,
    required this.onPressed,
    this.icon,
    this.color,
  });

  final String label;
  final AnswerKind kind;
  final VoidCallback onPressed;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Color c = color ??
        (kind == AnswerKind.positive
            ? AppTheme.correct
            : kind == AnswerKind.negative
                ? AppTheme.wrong
                : AppTheme.primary);
    final bool neutral = kind == AnswerKind.neutral;
    final Widget child = icon == null
        ? Text(label)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[Icon(icon, size: 18), const SizedBox(width: 6), Text(label)],
          );
    return SizedBox(
      height: 54,
      child: neutral
          ? OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: c,
                side: BorderSide(color: c.withValues(alpha: 0.6)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: child,
            )
          : FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: c,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: child,
            ),
    );
  }
}

/// 统一的倒计时呈现：普通态主题色，最后 3 秒变红加粗并配漏斗图标。
class Countdown extends StatelessWidget {
  const Countdown({
    super.key,
    required this.seconds,
    this.urgentSeconds = 3,
    this.label = '剩余',
    this.color,
  });

  final int seconds;
  final int urgentSeconds;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final bool urgent = seconds <= urgentSeconds;
    final Color c = urgent ? AppTheme.wrong : (color ?? AppTheme.textSecondary);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          urgent ? Icons.timer_off_outlined : Icons.schedule_rounded,
          size: 16,
          color: c,
        ),
        const SizedBox(width: 5),
        Text(
          '$label ${seconds}s',
          style: TextStyle(
            fontSize: 15,
            fontWeight: urgent ? FontWeight.w800 : FontWeight.w600,
            color: c,
          ),
        ),
      ],
    );
  }
}

/// 所有训练共用的结果弹层。
class ResultSheet extends StatelessWidget {
  ResultSheet({
    super.key,
    required this.title,
    required this.scoreText,
    required this.details,
    required this.bestText,
    required this.improved,
    required this.color,
    required this.onRetry,
    this.previousScore,
    this.currentScore,
    this.scoreDirection,
    this.scoreUnit,
    this.suggestionLabel,
    this.suggestionRoute,
    this.exerciseId,
    this.accuracy,
    this.baselineTip,
    this.showDifficultyButton = false,
  });

  final String title;
  final String scoreText;
  final List<String> details;
  final String bestText;
  final bool improved;
  final Color color;
  final VoidCallback onRetry;
  final double? previousScore;
  final double? currentScore;
  final ScoreDirection? scoreDirection;
  final String? scoreUnit;
  final String? suggestionLabel;
  final String? suggestionRoute;
  final String? exerciseId;
  final double? accuracy;
  final String? baselineTip;
  final bool showDifficultyButton;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String scoreText,
    required List<String> details,
    required String bestText,
    required bool improved,
    required Color color,
    required VoidCallback onRetry,
    double? previousScore,
    double? currentScore,
    ScoreDirection? scoreDirection,
    String? scoreUnit,
    String? suggestionLabel,
    String? suggestionRoute,
    String? exerciseId,
    double? accuracy,
    String? baselineTip,
    bool showDifficultyButton = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) => ResultSheet(
        title: title,
        scoreText: scoreText,
        details: details,
        bestText: bestText,
        improved: improved,
        color: color,
        previousScore: previousScore,
        currentScore: currentScore,
        scoreDirection: scoreDirection,
        scoreUnit: scoreUnit,
        suggestionLabel: suggestionLabel,
        suggestionRoute: suggestionRoute,
        exerciseId: exerciseId,
        accuracy: accuracy,
        baselineTip: baselineTip,
        onRetry: onRetry,
        showDifficultyButton: showDifficultyButton,
      ),
    );
  }

  /// 与上一次的差值文案。返回 null 表示无历史可比。
  String? _deltaText() {
    if (previousScore == null || currentScore == null || previousScore == 0) {
      return null;
    }
    final double diff = currentScore! - previousScore!;
    if (diff.abs() < 0.05) return '与上次持平';
    final bool higherBetter =
        scoreDirection != ScoreDirection.lowerIsBetter;
    final bool better = higherBetter ? diff > 0 : diff < 0;
    final String unit = scoreUnit ?? '';
    final String amount = unit.isEmpty
        ? diff.abs().round().toString()
        : diff.abs().toStringAsFixed(1);
    // 计时类：数值下降才是进步，故箭头按"是否变好"显示，不按数值方向。
    final String goodArrow = better ? '↑ 进步' : '↓ 回落';
    return '较上次 $goodArrow $amount $unit';
  }

  @override
  Widget build(BuildContext context) {
    final double bottom = MediaQuery.of(context).padding.bottom;
    final String? delta = _deltaText();
    final Widget sheet = Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.divider,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          SizedBox(height: 22),
          Icon(Icons.emoji_events_rounded, size: 46, color: color),
          SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          SizedBox(height: 6),
          if (improved)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.tint(color),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '新纪录',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          SizedBox(height: 8),
          Text(
            scoreText,
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: -1,
            ),
          ),
          SizedBox(height: 14),
          ...details.map<Widget>(
            (String line) => Padding(
              padding: EdgeInsets.symmetric(vertical: 3),
              child: Text(
                line,
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          ),
          SizedBox(height: 8),
          Text(
            bestText,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          if (delta != null) ...<Widget>[
            SizedBox(height: 6),
            Text(
              delta,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          if (exerciseId != null) ...<Widget>[
            SizedBox(height: 14),
            _FeedbackSection(
              exerciseId: exerciseId!,
              accuracy: accuracy,
              baselineTip: baselineTip,
              improved: improved,
              color: color,
            ),
          ],
          if (suggestionLabel != null && suggestionRoute != null) ...<Widget>[
            SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pushNamed(suggestionRoute!);
                },
                icon: Icon(Icons.auto_awesome_rounded, size: 16, color: color),
                label: Text('下一步试试：$suggestionLabel'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: color,
                  minimumSize: Size(0, 44),
                  side: BorderSide(color: color.withValues(alpha: 0.4)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
          SizedBox(height: 22),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      AppRoutes.home,
                      (Route<dynamic> route) => false,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size(0, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('返回首页'),
                ),
              ),
              if (showDifficultyButton) ...<Widget>[
                SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    // 只关结果层，回到训练页原有的难度选择器；不自动开始。
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: color,
                      minimumSize: const Size(0, 50),
                      side: BorderSide(color: color.withValues(alpha: 0.4)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('调整难度'),
                  ),
                ),
              ],
              SizedBox(width: showDifficultyButton ? 8 : 12),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onRetry();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('再来一次'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    // 平板限宽：结果弹层居中、不横向铺满。
    return Responsive.wrap(context, child: sheet);
  }
}

/// 结果页主观快评 + 针对性讲评。
/// 三行 1–5 评分（努力/专注/愉悦），点选即本地持久化；
/// 提交后按主观信号刷新改进点——「全对但太易 / 吃力但分低」不再被客观成绩掩盖。
class _FeedbackSection extends StatefulWidget {
  const _FeedbackSection({
    required this.exerciseId,
    required this.accuracy,
    required this.baselineTip,
    required this.improved,
    required this.color,
  });

  final String exerciseId;
  final double? accuracy;
  final String? baselineTip;
  final bool improved;
  final Color color;

  @override
  State<_FeedbackSection> createState() => _FeedbackSectionState();
}

class _FeedbackSectionState extends State<_FeedbackSection> {
  int _effort = 3;
  int _focus = 3;
  int _enjoyment = 3;
  SubjectiveFeedback? _saved;
  bool _saving = false;

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _saving = true);
    final SubjectiveFeedback feedback = SubjectiveFeedback(
      effort: clampRating(_effort),
      focus: clampRating(_focus),
      enjoyment: clampRating(_enjoyment),
    );
    await FeedbackService.instance.record(widget.exerciseId, feedback);
    if (mounted) setState(() => _saved = feedback);
  }

  Widget _row(String label, int value, ValueChanged<int> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 34,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ),
          ...List<int>.generate(5, (int i) => i + 1).map<Widget>((int n) {
            final bool active = n == value;
            return GestureDetector(
              onTap: () => onChanged(n),
              child: Container(
                width: 34,
                height: 30,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: active ? widget.color : AppTheme.divider,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$n',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : AppTheme.textSecondary,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String tip = _saved == null
        ? (widget.baselineTip ?? '再练一轮，让成绩更稳定')
        : coachingTip(
            improved: widget.improved,
            accuracy: widget.accuracy,
            feedback: _saved,
          );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.tint(widget.color),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.rate_review_rounded, size: 16, color: widget.color),
              const SizedBox(width: 6),
              Text(
                '这次感觉如何？（1 轻 / 5 重）',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _row('努力', _effort, (int v) => setState(() => _effort = v)),
          _row('专注', _focus, (int v) => setState(() => _focus = v)),
          _row('愉悦', _enjoyment, (int v) => setState(() => _enjoyment = v)),
          const SizedBox(height: 8),
          if (_saved == null)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check_rounded, size: 16),
                label: const Text('提交感受 · 看建议'),
                style: FilledButton.styleFrom(
                  backgroundColor: widget.color,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.lightbulb_outline_rounded,
                    size: 16, color: widget.color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '建议：$tip',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// 眩晕 / 高频闪烁类训练的统一样式安全提示条。
/// 用法：放在 TrainingIntro 下方即可。
class SafetyNotice extends StatelessWidget {
  const SafetyNotice({
    super.key,
    this.message = '如出现眩晕、恶心、复视或头痛，请立即停止并休息；症状持续请及时就医。',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        // 深色模式下跟主题切换，避免浅黄块在暗背景上刺眼
        color: AppTheme.darkMode
            ? const Color(0xFF3A2A12)
            : const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.darkMode
              ? const Color(0xFF8A6A1F)
              : const Color(0xFFFFD54F),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: AppTheme.darkMode
                ? const Color(0xFFFFB74D)
                : const Color(0xFFE65100),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: AppTheme.darkMode
                    ? const Color(0xFFFFCC80)
                    : const Color(0xFF8A4B08),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 训练页退出守卫：系统返回键/手势触发时弹确认，避免误触丢进度。
///
/// 用法：在 app.dart 的训练路由 builder 里包一层，无需改训练页内部代码。
/// ResultSheet 的「返回首页」「下一步试试」走的是程序化 pop（didPop=true），
/// 此处直接放行，不会被误拦。
class TrainingExitGuard extends StatelessWidget {
  const TrainingExitGuard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) return;
        final bool? shouldExit = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            title: const Text('结束本次训练？'),
            content: const Text('当前进度不会保存，本次成绩也不会记录。'),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('继续训练'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('退出'),
              ),
            ],
          ),
        );
        if (shouldExit == true && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: child,
    );
  }
}
