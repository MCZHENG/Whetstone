import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 任务转换：规则随机切换（数字奇偶 / 颜色冷暖），共 20 试。
/// 切换后的第一题天然更慢，这个差值就是「转换代价」。
class TaskSwitchPage extends StatefulWidget {
  TaskSwitchPage({super.key});

  @override
  State<TaskSwitchPage> createState() => _TaskSwitchPageState();
}

List<Color> _warmColors = <Color>[
  Color(0xFFFF6B6B),
  Color(0xFFF59E0B),
  Color(0xFFF97316),
];

List<Color> _coolColors = <Color>[
  Color(0xFF3B82F6),
  Color(0xFF10B981),
  Color(0xFF8B5CF6),
];

class _TaskSwitchPageState extends State<TaskSwitchPage> {
  static int totalTrials = 20;
  final Random _random = Random();

  bool _running = false;
  int _trial = 0;
  int _rule = 0; // 0=数字奇偶 1=颜色冷暖
  int _prevRule = -1; // 上一试的规则，用于判定切换试
  int _digit = 5;
  Color _color = _warmColors.first;
  int _correct = 0;

  final List<Duration> _repeatTimes = <Duration>[];
  final List<Duration> _switchTimes = <Duration>[];
  Stopwatch _stopwatch = Stopwatch();

  String get _ruleLabel =>
      _rule == 0 ? '按数字：奇数还是偶数？' : '按颜色：偏暖还是偏冷？';

  @override
  void dispose() {
    super.dispose();
  }

  void _start() {
    setState(() {
      _running = true;
      _trial = 0;
      _rule = _random.nextInt(2);
      _prevRule = -1;
      _correct = 0;
      _repeatTimes.clear();
      _switchTimes.clear();
    });
    _showStimulus();
  }

  void _showStimulus() {
    setState(() {
      _digit = 1 + _random.nextInt(9);
      final bool warm = _random.nextBool();
      final List<Color> palette = warm ? _warmColors : _coolColors;
      _color = palette[_random.nextInt(palette.length)];
      _trial++;
    });
    _stopwatch = Stopwatch()..start();
  }

  void _answer({required bool choseOdd, required bool choseWarm}) {
    if (!_running) return;

    bool right;
    if (_rule == 0) {
      right = (_digit.isOdd) == choseOdd;
    } else {
      right = _warmColors.contains(_color) == choseWarm;
    }

    final Duration elapsed = _stopwatch.elapsed;
    final bool isSwitchTrial = _prevRule != -1 && _prevRule != _rule;
    if (right) {
      _correct++;
      if (isSwitchTrial) {
        _switchTimes.add(elapsed);
      } else {
        _repeatTimes.add(elapsed);
      }
    }

    if (_trial >= totalTrials) {
      _finish();
      return;
    }

    // 下一试约一半概率切换规则。
    final bool willSwitch = _random.nextBool();
    _prevRule = _rule;
    setState(() {
      if (willSwitch) _rule = 1 - _rule;
    });
    _showStimulus();
  }

  double _mean(List<Duration> list) {
    if (list.isEmpty) return 0;
    final int total = list
        .map((Duration d) => d.inMilliseconds)
        .reduce((int a, int b) => a + b);
    return total / list.length;
  }

  Future<void> _finish() async {
    setState(() => _running = false);
    final double repeatMean = _mean(_repeatTimes);
    final double switchMean = _mean(_switchTimes);
    final double cost = _switchTimes.isEmpty || _repeatTimes.isEmpty
        ? 0
        : switchMean - repeatMean;

    // 用已记录的每试用时估算总时长；全答错时按每试 1 秒兜底。
    final int measuredMs = <Duration>[..._repeatTimes, ..._switchTimes]
        .map((Duration d) => d.inMilliseconds)
        .fold<int>(0, (int a, int b) => a + b);
    final int durationSec = measuredMs > 0
        ? (measuredMs / 1000).round()
        : totalTrials;

    await submitTrainingResult(
      context,
      exerciseId: 'task_switch',
      score: _correct.toDouble(),
      accuracy: _correct / totalTrials * 100,
      durationSec: durationSec,
      title: '任务转换完成',
      scoreText: '$_correct / $totalTrials 题正确',
      details: <String>[
        if (_repeatTimes.isNotEmpty)
          '重复均时 ${repeatMean.round()} ms',
        if (_switchTimes.isNotEmpty)
          '切换均时 ${switchMean.round()} ms',
        if (_switchTimes.isNotEmpty && _repeatTimes.isNotEmpty)
          '转换代价 ${cost.round()} ms（随练习会收窄）',
        '切换后的第一题更慢是正常现象',
      ],
      onRetry: _start,
    );
  }

  void _reset() {
    setState(() {
      _running = false;
      _trial = 0;
      _correct = 0;
      _repeatTimes.clear();
      _switchTimes.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('任务转换')),
      body: SafeArea(
        child: SingleChildScrollView(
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
                icon: Icons.swap_vert_rounded,
                color: AppTheme.switching,
                title: '切换后的第一题，天然更慢',
                description:
                    '规则随机切换：有时按数字判奇偶，有时按颜色判冷暖。两种均时的差值就是「转换代价」——看它随练习收窄。共 20 试。',
              ),
              SizedBox(height: 18),
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: _running
                    ? Column(
                        children: <Widget>[
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.tint(AppTheme.switching),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              _ruleLabel,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.switching,
                              ),
                            ),
                          ),
                          SizedBox(height: 18),
                          Text(
                            '$_digit',
                            style: TextStyle(
                              fontSize: 72,
                              fontWeight: FontWeight.w900,
                              color: _color,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            '第 $_trial / $totalTrials 试 · 正确 $_correct',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: <Widget>[
                          Text(
                            _trial > 0
                                ? '上一轮完成：$_correct / $totalTrials 正确'
                                : '点「开始」出第一题',
                            style: TextStyle(
                              fontSize: 15,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
              ),
              SizedBox(height: 18),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _answerButton(
                      label: '奇数',
                      enabled: _running && _rule == 0,
                      color: AppTheme.switching,
                      onTap: () => _answer(choseOdd: true, choseWarm: false),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _answerButton(
                      label: '偶数',
                      enabled: _running && _rule == 0,
                      color: AppTheme.switching,
                      onTap: () => _answer(choseOdd: false, choseWarm: false),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _answerButton(
                      label: '偏暖',
                      enabled: _running && _rule == 1,
                      color: AppTheme.switching,
                      onTap: () => _answer(choseOdd: false, choseWarm: true),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _answerButton(
                      label: '偏冷',
                      enabled: _running && _rule == 1,
                      color: AppTheme.switching,
                      onTap: () => _answer(choseOdd: false, choseWarm: false),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _running ? null : _reset,
                      style: OutlinedButton.styleFrom(
                        minimumSize: Size(0, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: Icon(Icons.refresh_rounded),
                      label: Text('重置'),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _running ? null : _start,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.switching,
                        foregroundColor: Colors.white,
                        minimumSize: Size(0, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: Icon(Icons.play_arrow_rounded),
                      label: Text('开始'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _answerButton({
    required String label,
    required bool enabled,
    required Color color,
    required VoidCallback onTap,
  }) {
    return OutlinedButton(
      onPressed: enabled ? onTap : null,
      style: OutlinedButton.styleFrom(
        backgroundColor: enabled ? AppTheme.tint(color) : AppTheme.surface,
        side: BorderSide(
          color: enabled ? color : AppTheme.divider,
          width: 1.4,
        ),
        minimumSize: Size(0, 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: enabled ? color : AppTheme.textSecondary,
        ),
      ),
    );
  }
}
