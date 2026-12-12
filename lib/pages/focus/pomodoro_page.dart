import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 专注计时：番茄钟，一段时间只做一件事。
class PomodoroPage extends StatefulWidget {
  PomodoroPage({super.key});

  @override
  State<PomodoroPage> createState() => _PomodoroPageState();
}

class _PomodoroPageState extends State<PomodoroPage> {
  static List<int> _focusMinutes = <int>[25, 15, 5];
  static List<String> _focusLabels = <String>['25 分钟', '15 分钟', '5 分钟'];
  static int _breakMinutes = 5;

  Timer? _timer;
  int _focusIndex = 0;
  bool _isBreak = false;
  int _totalSeconds = 25 * 60;
  int _remaining = 25 * 60;
  bool _running = false;
  bool _paused = false;
  int _completed = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _setFocus(int index) {
    if (_running) return;
    setState(() {
      _focusIndex = index;
      _isBreak = false;
      _totalSeconds = _focusMinutes[index] * 60;
      _remaining = _totalSeconds;
    });
  }

  void _start() {
    _isBreak = false;
    _totalSeconds = _focusMinutes[_focusIndex] * 60;
    _remaining = _totalSeconds;
    _paused = false;
    _running = true;
    setState(() {});
    _tick();
  }

  void _tick() {
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), (Timer timer) {
      if (_paused) return;
      if (!mounted) return;
      setState(() => _remaining--);
      if (_remaining <= 0) {
        _timer?.cancel();
        if (_isBreak) {
          setState(() {
            _isBreak = false;
            _running = false;
            _remaining = 0;
          });
        } else {
          _finishFocus();
        }
      }
    });
  }

  Future<void> _finishFocus() async {
    _timer?.cancel();
    setState(() {
      _completed++;
      _isBreak = true;
      _totalSeconds = _breakMinutes * 60;
      _remaining = _breakMinutes * 60;
      _running = false;
      _paused = false;
    });

    await submitTrainingResult(
      context,
      exerciseId: 'pomodoro',
      score: _completed.toDouble(),
      title: '专注完成',
      scoreText: '${_completed} 次',
      details: <String>[
        '本轮专注 ${_focusMinutes[_focusIndex]} 分钟',
        '接下来休息 $_breakMinutes 分钟',
        '走神了就轻轻拉回来，这个动作本身就是在练',
      ],
      onRetry: _start,
      durationSec: _focusMinutes[_focusIndex] * 60,
    );
  }

  void _togglePause() {
    if (_paused) {
      _resume();
    } else {
      _pause();
    }
  }

  void _pause() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _paused = true;
    });
  }

  void _resume() {
    setState(() {
      _running = true;
      _paused = false;
    });
    _tick();
  }

  void _stopSession() {
    if (_isBreak) {
      _reset();
    } else {
      _finishFocus();
    }
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _paused = false;
      _isBreak = false;
      _remaining = _focusMinutes[_focusIndex] * 60;
      _totalSeconds = _remaining;
    });
  }

  void _startBreak() {
    _isBreak = true;
    _totalSeconds = _breakMinutes * 60;
    _remaining = _totalSeconds;
    _paused = false;
    _running = true;
    setState(() {});
    _tick();
  }

  String get _formatted {
    final int m = _remaining ~/ 60;
    final int s = _remaining % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('专注计时')),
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
                icon: Icons.timer_rounded,
                color: AppTheme.pomodoro,
                title: '一次只做一件事',
                description:
                    '走神了就轻轻拉回来，这个「拉回来」的动作本身就是在练。关掉通知，只留一个窗口。',
              ),
              SizedBox(height: 18),
              if (!_running && !_paused)
                LevelSelector(
                  labels: _focusLabels,
                  selected: _focusIndex,
                  color: AppTheme.pomodoro,
                  onChanged: _setFocus,
                ),
              Spacer(),
              Center(
                child: Text(
                  _formatted,
                  style: TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.pomodoro,
                    letterSpacing: -2,
                  ),
                ),
              ),
              SizedBox(height: 8),
              Center(
                child: Text(
                  _isBreak ? '休息 · BREAK' : '专注 · FOCUS',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              SizedBox(height: 20),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _totalSeconds == 0
                      ? 0
                      : (_remaining / _totalSeconds).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: AppTheme.divider,
                  color: _isBreak ? AppTheme.tap : AppTheme.pomodoro,
                ),
              ),
              SizedBox(height: 12),
              Center(
                child: Text(
                  '今日完成 $_completed 次专注',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              Spacer(),
              if (!_running && !_paused)
                ActionButton(
                  label: _isBreak ? '开始休息' : '开始专注',
                  icon: Icons.play_arrow_rounded,
                  color: _isBreak ? AppTheme.tap : AppTheme.pomodoro,
                  onPressed: _isBreak ? _startBreak : _start,
                )
              else
                TrainingControls(
                  paused: _paused,
                  color: _isBreak ? AppTheme.tap : AppTheme.pomodoro,
                  onTogglePause: _togglePause,
                  onStop: _stopSession,
                  stopLabel: _isBreak ? '结束休息' : '结束并查看成绩',
                ),
              if (_remaining < _totalSeconds)
                TextButton(onPressed: _reset, child: Text('重置')),
            ],
          ),
        ),
      ),
    );
  }
}
