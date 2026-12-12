import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/exercises.dart';
import '../../data/logic_puzzles.dart';
import '../../services/adaptive_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 约束推理（G12）训练 · 线索推理。
/// 限时？不限——推理训练若计时会把 R 轴测量污染成速度测量。
/// 线索常驻不折叠——折叠会额外占用 M 工作记忆，污染 R 轴。
class LogicPage extends StatefulWidget {
  LogicPage({super.key});

  @override
  State<LogicPage> createState() => _LogicPageState();
}

class _LogicPageState extends State<LogicPage> {
  static const int minLevel = 1;
  static const int maxLevel = 4;
  static const int questionsPerRound = 8;
  static const String exerciseId = 'logic';

  int _level = 2;
  List<LogicPuzzle> _puzzles = <LogicPuzzle>[];
  int _index = 0;
  int _correct = 0;
  int _answered = 0;
  int? _picked;
  bool _running = false;
  bool _finished = false;
  String _feedback = '';

  @override
  void initState() {
    super.initState();
    _loadLevel();
  }

  Future<void> _loadLevel() async {
    final int saved = await AdaptiveService.loadLevel(
      exerciseId,
      minLevel: minLevel,
      maxLevel: maxLevel,
    );
    if (mounted) setState(() => _level = saved);
  }

  LogicPuzzle? get _current =>
      _running && _index < _puzzles.length ? _puzzles[_index] : null;

  void _start() {
    final int seed = DateTime.now().millisecondsSinceEpoch;
    final List<LogicPuzzle> puzzles = generateLogicPuzzles(seed, _level,
        count: questionsPerRound);
    if (puzzles.isEmpty) {
      // 极端情况下生成器没凑够，退回低一档保证可玩。
      final int fallback = _level > minLevel ? _level - 1 : _level;
      final List<LogicPuzzle> retry =
          generateLogicPuzzles(seed + 1, fallback, count: questionsPerRound);
      if (retry.isEmpty) return;
      setState(() {
        _level = fallback;
        _puzzles = retry;
      });
    } else {
      setState(() => _puzzles = puzzles);
    }
    setState(() {
      _index = 0;
      _correct = 0;
      _answered = 0;
      _picked = null;
      _feedback = '';
      _running = true;
      _finished = false;
    });
  }

  /// 作答：点了即刻判定并展示推理链，不允许改答案。
  void _answer(int optionIndex) {
    final LogicPuzzle? p = _current;
    if (p == null || _picked != null) return;
    final bool correct = optionIndex == p.answer;
    setState(() {
      _picked = optionIndex;
      _answered++;
      if (correct) {
        _correct++;
        _feedback = '正确。${_reasonChain(p)}';
      } else {
        _feedback = '答案是${p.people[p.answer]}。${_reasonChain(p)}';
      }
    });
  }

  /// 推理链讲评：用「有/没有」的最简表述，点明交叉排除的关键。
  String _reasonChain(LogicPuzzle p) {
    final List<String> parts = p.clues
        .map<String>((LogicClue c) => describeClue(c, p))
        .toList();
    return '${p.people[p.answer]}同时满足：${parts.join('、')}';
  }

  void _next() {
    if (_picked == null) return;
    if (_index + 1 >= _puzzles.length) {
      _finish();
      return;
    }
    setState(() {
      _index++;
      _picked = null;
      _feedback = '';
    });
  }

  Future<void> _finish() async {
    setState(() {
      _running = false;
      _finished = true;
    });
    final double accuracy = _answered == 0
        ? 0
        : _correct / _answered * 100;

    // 自适应：正确率 ≥85% 升档，<60% 降档（推理档位跨度大，门槛更保守）。
    final bool? good = accuracy >= 85 ? true : (accuracy < 60 ? false : null);
    final AdaptiveOutcome outcome = await AdaptiveService.record(
      exerciseId,
      good: good,
      minLevel: minLevel,
      maxLevel: maxLevel,
    );

    await submitTrainingResult(
      context,
      exerciseId: exerciseId,
      score: _correct.toDouble(),
      accuracy: accuracy,
      minAccuracy: 60,
      durationSec: null,
      title: '线索推理完成',
      scoreText: '${_correct} / ${_answered} 题',
      details: <String>[
        '答对 $_correct 题 · 正确率 ${accuracy.round()}%',
        '第 $_level 档 · 每题约 ${_puzzles.isEmpty ? 0 : _puzzles.first.reasoningSteps} 条线索',
        if (outcome.hint.isNotEmpty) outcome.hint,
      ],
      onRetry: _start,
    );
  }

  @override
  Widget build(BuildContext context) {
    final LogicPuzzle? p = _current;
    final double hPad = Responsive.horizontalPadding(context);
    return Scaffold(
      appBar: AppBar(title: Text(findExercise(exerciseId)!.title)),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarIconBrightness:
              Theme.of(context).brightness == Brightness.dark
                  ? Brightness.light
                  : Brightness.dark,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 28),
            child: Column(
              children: <Widget>[
                TrainingIntro(
                  icon: Icons.psychology_rounded,
                  color: AppTheme.logic,
                  title: '规则：按线索推出是谁',
                  description:
                      '下方列出每个人的已知特征，上方线索描述的是「要找的那个人」。逐条核对，选出符合全部线索的人。不限时，慢一点想清楚更好。',
                ),
                const SizedBox(height: 10),
                const SafetyNotice(
                  message: '推理题无闪烁与快速移动，可放心练习；卡住时先逐条排除，不必急着选。',
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      '难度',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    Text(
                      '第 ${_index + (_running ? 1 : 0)} / ${questionsPerRound} 题',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LevelSelector(
                  labels: logicLevels
                      .map<String>((LogicLevelConfig c) => c.label)
                      .toList(),
                  selected: _level - 1,
                  color: AppTheme.logic,
                  onChanged: (int i) {
                    if (_running) return;
                    final int level = i + 1;
                    setState(() => _level = level);
                    AdaptiveService.setLevel(exerciseId, level);
                  },
                ),
                const SizedBox(height: 18),
                if (_running && p != null) ...<Widget>[
                  _buildClueCard(p),
                  const SizedBox(height: 12),
                  _buildPeopleCards(p),
                  const SizedBox(height: 16),
                  Text(
                    describeQuestion(p),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildOptions(p),
                  const SizedBox(height: 14),
                  if (_feedback.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.tint(AppTheme.logic),
                        borderRadius:
                            BorderRadius.circular(AppTheme.radius - 4),
                      ),
                      child: Text(
                        _feedback,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  if (_picked != null)
                    ActionButton(
                      label:
                          _index + 1 >= _puzzles.length ? '查看成绩' : '下一题',
                      icon: Icons.arrow_forward_rounded,
                      color: AppTheme.logic,
                      onPressed: _next,
                    )
                  else
                    ActionButton(
                      label: '结束并查看成绩',
                      icon: Icons.stop_rounded,
                      color: AppTheme.logic,
                      onPressed: _finish,
                    ),
                ],
                if (!_running && !_finished)
                  ActionButton(
                    label: '开始 $_level 档 · 8 题',
                    icon: Icons.play_arrow_rounded,
                    color: AppTheme.logic,
                    onPressed: _start,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClueCard(LogicPuzzle p) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '线索（${p.clues.length} 条）',
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          ...p.clues.asMap().entries.map<Widget>((MapEntry<int, LogicClue> e) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.tint(AppTheme.logic),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      '${e.key + 1}',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.logic,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      describeClue(e.value, p),
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  /// 已知信息表：每个人的特征。用户据此与线索逐条核对、交叉排除。
  Widget _buildPeopleCards(LogicPuzzle p) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '已知特征',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 10),
          ...p.people.asMap().entries.map<Widget>((MapEntry<int, String> e) {
            final int person = e.key;
            final int mask = p.trueWorld[person];
            final List<String> traits = <String>[];
            for (int t = 0; t < p.traitWords.length; t++) {
              if (mask & (1 << t) != 0) traits.add(p.traitWords[t]);
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: 40,
                    child: Text(
                      e.value,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      traits.isEmpty ? '无明显特征' : traits.join(' · '),
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildOptions(LogicPuzzle p) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = constraints.maxWidth >= 520 ? 3 : 2;
        final double gap = 10;
        final double width =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: p.options.asMap().entries.map<Widget>((MapEntry<int, int> e) {
            final int option = e.value;
            final bool picked = _picked == option;
            final bool isAnswer = _picked != null && option == p.answer;
            final bool wrongPick = picked && option != p.answer;
            return SizedBox(
              width: width,
              height: 54,
              child: OutlinedButton(
                onPressed: _picked == null ? () => _answer(option) : null,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: isAnswer
                        ? AppTheme.correct
                        : wrongPick
                            ? AppTheme.reaction
                            : AppTheme.divider,
                    width: picked || isAnswer ? 2 : 1,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  p.people[option],
                  style: TextStyle(
                    fontSize: 15,
                    color: isAnswer
                        ? AppTheme.correct
                        : wrongPick
                            ? AppTheme.reaction
                            : AppTheme.textPrimary,
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
