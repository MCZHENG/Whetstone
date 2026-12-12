import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 消除回读：句子自动推进，读到的当下就读懂，不许倒回。
/// M-14：每句配 1 道理解题，读完后逐题作答，理解率 <60% 降速一档。
class NoRegressionPage extends StatefulWidget {
  NoRegressionPage({super.key});

  @override
  State<NoRegressionPage> createState() => _NoRegressionPageState();
}

class _Question {
  const _Question(this.sentence, this.question, this.options, this.answer);

  final String sentence;
  final String question;
  final List<String> options;
  final int answer; // 正确选项下标
}

enum _Phase { intro, reading, quiz, done }

class _NoRegressionPageState extends State<NoRegressionPage> {
  static const List<_Question> _items = <_Question>[
    _Question(
      '速读的真正门槛不是眼球转速，而是让眼睛别总往回看。',
      '这段文字说速读的主要障碍是？',
      <String>['眼球转得慢', '眼睛总往回看', '看得字太少'],
      1,
    ),
    _Question(
      '眼睛跟得住、视幅展得开、回读少，速度才可能真正提上来。',
      '下面哪项不是提升速度的条件？',
      <String>['眼睛跟得住', '视幅展得开', '反复回读'],
      2,
    ),
    _Question(
      '孩子读得慢，多数时候卡在逐字和回读这两块减速带上。',
      '读得慢的常见原因是？',
      <String>['逐字和回读', '看得太快', '字太大'],
      0,
    ),
    _Question(
      '遇到没读懂的句子别急着重看，先往前读完整段再回头。',
      '没读懂时应该先怎么做？',
      <String>['立刻重看', '继续往前读', '放弃整段'],
      1,
    ),
    _Question(
      '用笔尖或手指当节奏器锁住视线，比靠意志力硬撑有效得多。',
      '锁住视线更有效的办法是？',
      <String>['靠意志力', '用笔尖当节奏器', '闭眼休息'],
      1,
    ),
    _Question(
      '读完之后合上书，能讲清楚主旨，才算真正读懂了这一段。',
      '怎样才算真正读懂？',
      <String>['读得很快', '能讲清主旨', '看了很多遍'],
      1,
    ),
  ];
  static const List<double> _staySeconds = <double>[5, 3.5, 2.5];
  static const List<String> _levelLabels = <String>['5 秒', '3.5 秒', '2.5 秒'];

  Timer? _timer;
  int _level = 0;
  _Phase _phase = _Phase.intro;
  int _index = 0;
  double _progress = 0;
  int _tick = 0;
  bool _paused = false;
  final List<int?> _answers = <int?>[]; // 每题所选答案下标，null=未答

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    _index = 0;
    _tick = 0;
    _progress = 0;
    _answers
      ..clear()
      ..addAll(List<int?>.filled(_items.length, null));
    _paused = false;
    _phase = _Phase.reading;
    setState(() {});
    _scheduleTick();
  }

  void _scheduleTick() {
    _timer = Timer.periodic(const Duration(milliseconds: 100), (Timer timer) {
      if (_paused || !mounted) return;
      _tick++;
      final double totalTicks = _staySeconds[_level] * 10;
      setState(() => _progress = (_tick / totalTicks).clamp(0.0, 1.0));
      if (_tick >= totalTicks) _next();
    });
  }

  void _next() {
    _timer?.cancel();
    if (_index + 1 >= _items.length) {
      // 全部句子读完，进入答题阶段
      setState(() {
        _paused = false;
        _phase = _Phase.quiz;
        _index = 0;
        _progress = 1;
      });
      return;
    }
    _index++;
    _tick = 0;
    _progress = 0;
    setState(() {});
    _scheduleTick();
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
  }

  /// 提前结束阅读，直接进入答题，保证仍按真实作答结算。
  void _finishReading() {
    _timer?.cancel();
    setState(() {
      _paused = false;
      _phase = _Phase.quiz;
      _index = 0;
      _progress = 1;
    });
  }

  void _answer(int option) {
    if (_phase != _Phase.quiz) return;
    setState(() => _answers[_index] = option);
  }

  int get _correctCount {
    int c = 0;
    for (int i = 0; i < _items.length; i++) {
      if (_answers[i] == _items[i].answer) c++;
    }
    return c;
  }

  double get _comprehension =>
      _correctCount / _items.length * 100;

  Future<void> _finish() async {
    _timer?.cancel();
    setState(() {
      _paused = false;
      _phase = _Phase.done;
    });
    final double comp = _comprehension;
    final int before = _level;
    // 理解率 <60% 降速一档（停留时间更长）
    if (comp < 60 && _level < _staySeconds.length - 1) {
      setState(() => _level++);
    }

    final double score = (_level + 1).toDouble();
    final List<String> details = <String>[
      '读完全部 ${_items.length} 句 · 答对 $_correctCount / ${_items.length} 题',
      '理解率 ${comp.round()}%',
      comp < 60
          ? (before < _staySeconds.length - 1
              ? '理解率不足 60%，每句停留已放慢到 ${_staySeconds[_level]} 秒'
              : '理解率不足 60%，已是慢档，建议先练「固定点凝视」')
          : '理解率达标，保持当前节奏',
      '读完一整轮再答题，才是正确的验证时机',
    ];
    await submitTrainingResult(
      context,
      exerciseId: 'no_regression',
      score: score,
      accuracy: comp,
      durationSec: (_staySeconds[before] * _items.length).round(),
      title: '消除回读完成',
      scoreText: '${_levelLabels[_level]}档',
      details: details,
      onRetry: _start,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('消除回读')),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            Responsive.horizontalPadding(context),
            8,
            Responsive.horizontalPadding(context),
            28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TrainingIntro(
                icon: Icons.forward_rounded,
                color: AppTheme.flow,
                title: '目标：一行只读一遍',
                description:
                    '句子自动往下走，读到的当下就尽量读懂。读完统一答题，验证是否真的读懂了。',
              ),
              const SizedBox(height: 18),
              if (_phase == _Phase.intro) ...<Widget>[
                Text('每句停留',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    )),
                const SizedBox(height: 8),
                LevelSelector(
                  labels: _levelLabels,
                  selected: _level,
                  color: AppTheme.flow,
                  onChanged: (int i) => setState(() => _level = i),
                ),
              ],
              const SizedBox(height: 22),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: _phase == _Phase.reading
                      ? _buildReading()
                      : _phase == _Phase.quiz
                          ? _buildQuiz()
                          : _buildIntroOrDone(),
                ),
              ),
              const SizedBox(height: 16),
              if (_phase == _Phase.reading)
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 8,
                    backgroundColor: AppTheme.divider,
                    color: AppTheme.flow,
                  ),
                ),
              const SizedBox(height: 12),
              if (_phase == _Phase.reading)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          '进度 ${_index + 1} / ${_items.length} 句',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TrainingControls(
                      paused: _paused,
                      color: AppTheme.flow,
                      onTogglePause: _togglePause,
                      onStop: _finishReading,
                      stopLabel: '结束阅读，去答题',
                    ),
                  ],
                ),
              if (_phase == _Phase.quiz)
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _index > 0
                            ? () => setState(() => _index--)
                            : null,
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: const Text('上一题'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _index < _items.length - 1
                          ? FilledButton.icon(
                              onPressed: _answers[_index] == null
                                  ? null
                                  : () => setState(() => _index++),
                              icon: const Icon(Icons.arrow_forward_rounded),
                              label: const Text('下一题'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.flow,
                              ),
                            )
                          : FilledButton.icon(
                              onPressed: _answers[_index] == null
                                  ? null
                                  : _finish,
                              icon: const Icon(Icons.check_rounded),
                              label: const Text('查看结果'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.flow,
                              ),
                            ),
                    ),
                  ],
                ),
              if (_phase == _Phase.intro)
                ActionButton(
                  label: '开始阅读',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.flow,
                  onPressed: _start,
                )
              else if (_phase == _Phase.done)
                ActionButton(
                  label: '再来一次',
                  icon: Icons.refresh_rounded,
                  color: AppTheme.flow,
                  onPressed: _start,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIntroOrDone() {
    return Center(
      child: Text(
        _phase == _Phase.done
            ? '答对 $_correctCount / ${_items.length} 题 · 理解率 ${_comprehension.round()}%'
            : '读完 ${_items.length} 句后，会逐句问一道理解题\n读完别回头，当下就读懂',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 18,
          height: 1.6,
          fontWeight: FontWeight.w600,
          color: _phase == _Phase.done ? AppTheme.flow : AppTheme.textPrimary,
        ),
      ),
    );
  }

  Widget _buildReading() {
    final bool finishedReading = _index >= _items.length - 1 && _progress >= 1;
    return Center(
      child: Text(
        finishedReading ? '读完了，准备答题' : _items[_index].sentence,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 20,
          height: 1.6,
          fontWeight: FontWeight.w600,
          color: finishedReading ? AppTheme.flow : AppTheme.textPrimary,
        ),
      ),
    );
  }

  Widget _buildQuiz() {
    final _Question q = _items[_index];
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            '第 ${_index + 1} / ${_items.length} 题',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 10),
          Text(
            q.question,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            q.sentence,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          ...q.options.asMap().entries.map<Widget>(
                (MapEntry<int, String> e) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OutlinedButton(
                    onPressed: () => _answer(e.key),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: _answers[_index] == e.key
                          ? AppTheme.tint(AppTheme.flow)
                          : Colors.transparent,
                      side: BorderSide(
                        color: _answers[_index] == e.key
                            ? AppTheme.flow
                            : AppTheme.divider,
                        width: _answers[_index] == e.key ? 2 : 1,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      e.value,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: _answers[_index] == e.key
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: _answers[_index] == e.key
                            ? AppTheme.flow
                            : AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
