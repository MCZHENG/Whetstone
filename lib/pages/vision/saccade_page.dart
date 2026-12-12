import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 两点速读：左右交替闪现数字，看到目标立刻命中。
class SaccadePage extends StatefulWidget {
  SaccadePage({super.key});

  @override
  State<SaccadePage> createState() => _SaccadePageState();
}

class _SaccadePageState extends State<SaccadePage> {
  static int _targetNumber = 7;
  static int _duration = 30;
  static List<String> _speedLabels = <String>['慢', '中', '快'];
  static List<int> _flashMs = <int>[1200, 800, 500];

  final Random _random = Random();
  Timer? _countdown;
  Timer? _flashTimer;
  int _speed = 1;
  int _remaining = _duration;
  int _shown = 0;
  int _hits = 0;
  int _misses = 0;
  int _falseAlarms = 0;
  bool _left = true;
  int? _currentDigit;
  bool _running = false;
  bool _paused = false;

  @override
  void dispose() {
    _countdown?.cancel();
    _flashTimer?.cancel();
    super.dispose();
  }

  void _start() {
    _countdown?.cancel();
    _flashTimer?.cancel();
    _remaining = _duration;
    _shown = 0;
    _hits = 0;
    _misses = 0;
    _falseAlarms = 0;
    _running = true;
    _paused = false;
    setState(() {});
    _nextDigit();
    _countdown = Timer.periodic(Duration(seconds: 1), (Timer t) {
      if (_paused || !mounted) return;
      setState(() => _remaining--);
      if (_remaining <= 0) _finish();
    });
  }

  void _nextDigit() {
    _flashTimer?.cancel();
    _left = !_left;
    final bool isTarget = _random.nextDouble() < 0.3;
    final int digit = isTarget
        ? _targetNumber
        : <int>[1, 2, 3, 4, 5, 6, 8, 9][_random.nextInt(8)];
    setState(() {
      _currentDigit = digit;
      _shown++;
    });
    _flashTimer = Timer(
      Duration(milliseconds: _flashMs[_speed]),
      () {
        if (_paused || !mounted) return;
        setState(() => _currentDigit = null);
        _flashTimer = Timer(
          Duration(milliseconds: 180),
          () {
            if (_paused || !mounted) return;
            _nextDigit();
          },
        );
      },
    );
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (!_paused) _nextDigit();
  }

  void _hit() {
    if (!_running || _paused) return;
    if (_currentDigit == _targetNumber) {
      _hits++;
    } else {
      _falseAlarms++;
    }
    setState(() {});
  }

  void _miss() {
    if (!_running || _paused) return;
    if (_currentDigit != null && _currentDigit != _targetNumber) {
      _misses++;
    }
    setState(() {});
  }

  Future<void> _finish() async {
    _countdown?.cancel();
    _flashTimer?.cancel();
    _running = false;
    _paused = false;
    setState(() => _currentDigit = null);

    final int judged = _hits + _misses + _falseAlarms;
    final double accuracy = judged == 0 ? 0 : _hits / judged * 100;
    await submitTrainingResult(
      context,
      exerciseId: 'saccade',
      score: _hits.toDouble(),
      accuracy: accuracy,
      durationSec: _duration,
      title: '两点速读完成',
      scoreText: '$_hits 次',
      details: <String>[
        '目标数字 $_targetNumber · 命中 $_hits / 漏 $_misses / 误 $_falseAlarms',
        '${_speedLabels[_speed]}档 · 闪现 ${_flashMs[_speed]}ms',
        '练落点准、停顿短',
      ],
      onRetry: _start,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('两点速读')),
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
                icon: Icons.swap_horiz_rounded,
                color: AppTheme.saccade,
                title: '目标数字 $_targetNumber · 见到就命中',
                description:
                    '操作顺序：① 屏幕左右快速交替闪现数字 → ② 看到目标数字 $_targetNumber 点「命中」，不是就点「不是」→ ③ 看漏或点错都会计入记录。练落点准、停顿短。',
              ),
              SizedBox(height: 10),
              const SafetyNotice(),
              SizedBox(height: 16),
              LevelSelector(
                labels: _speedLabels,
                selected: _speed,
                color: AppTheme.saccade,
                onChanged: (int i) {
                  if (_running) return;
                  setState(() => _speed = i);
                },
              ),
              SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Countdown(seconds: _remaining, color: AppTheme.saccade),
                  Text('命中 $_hits · 漏 $_misses · 误 $_falseAlarms',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      )),
                ],
              ),
              SizedBox(height: 12),
              Container(
                height: Responsive.scale(context, 220),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Center(
                        child: _currentDigit != null && _left
                            ? Text('$_currentDigit',
                                style: TextStyle(
                                  fontSize: 64,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.saccade,
                                ))
                            : Text('—',
                                style: TextStyle(
                                  fontSize: 40,
                                  color: AppTheme.divider,
                                )),
                      ),
                    ),
                    Container(width: 1, color: AppTheme.divider),
                    Expanded(
                      child: Center(
                        child: _currentDigit != null && !_left
                            ? Text('$_currentDigit',
                                style: TextStyle(
                                  fontSize: 64,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.saccade,
                                ))
                            : Text('—',
                                style: TextStyle(
                                  fontSize: 40,
                                  color: AppTheme.divider,
                                )),
                      ),
                    ),
                  ],
                ),
              ),
              Spacer(),
              Row(
                children: <Widget>[
                  Expanded(
                    child: AnswerButton(
                      label: '不是',
                      kind: AnswerKind.negative,
                      icon: Icons.close_rounded,
                      onPressed: _miss,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: AnswerButton(
                      label: '命中',
                      kind: AnswerKind.positive,
                      icon: Icons.check_rounded,
                      onPressed: _hit,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14),
              if (!_running)
                ActionButton(
                  label: '开始 · 30 秒',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.saccade,
                  onPressed: _start,
                )
              else
                TrainingControls(
                  paused: _paused,
                  color: AppTheme.saccade,
                  onTogglePause: _togglePause,
                  onStop: _finish,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
