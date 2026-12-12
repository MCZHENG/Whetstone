import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

class TapPage extends StatefulWidget {
  TapPage({super.key});

  @override
  State<TapPage> createState() => _TapPageState();
}

class _TapPageState extends State<TapPage> {
  static int durationSeconds = 10;

  Timer? _timer;
  Stopwatch? _stopwatch;
  int _remaining = durationSeconds;
  int _taps = 0;
  bool _running = false;
  bool _finished = false;
  bool _paused = false;

  // 分段 CPS：记录每一秒内的点击增量，结束时算峰值。
  int _lastMarkedSecond = 0;
  int _tapsAtLastMark = 0;
  final List<int> _perSecond = <int>[];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _taps = 0;
    _remaining = durationSeconds;
    _running = true;
    _finished = false;
    _paused = false;
    _lastMarkedSecond = 0;
    _tapsAtLastMark = 0;
    _perSecond.clear();

    _stopwatch = Stopwatch()..start();
    _timer?.cancel();
    _timer = Timer.periodic(Duration(milliseconds: 50), (Timer timer) {
      if (_paused || !mounted) return;
      _markSecond();
      final int left = durationSeconds - _stopwatch!.elapsed.inSeconds;
      setState(() => _remaining = left > 0 ? left : 0);
      if (_stopwatch!.elapsed.inMilliseconds >= durationSeconds * 1000) {
        _finish();
      }
    });
    setState(() {});
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _stopwatch?.stop();
    } else {
      _stopwatch?.start();
    }
  }

  void _markSecond() {
    final int second = _stopwatch!.elapsed.inSeconds;
    if (second > _lastMarkedSecond) {
      _perSecond.add(_taps - _tapsAtLastMark);
      _tapsAtLastMark = _taps;
      _lastMarkedSecond = second;
    }
  }

  void _onTap() {
    if (!_running || _finished || _paused) return;
    setState(() => _taps++);
  }

  Future<void> _finish() async {
    _timer?.cancel();
    _markSecond();
    if (_perSecond.length < durationSeconds) {
      _perSecond.add(_taps - _tapsAtLastMark);
    }
    final int peak = _perSecond.isEmpty
        ? 0
        : _perSecond.reduce((int a, int b) => a > b ? a : b);
    final double averageCps = _taps / durationSeconds;

    setState(() {
      _running = false;
      _finished = true;
      _paused = false;
      _remaining = 0;
    });

    final double score = _taps.toDouble();

    await submitTrainingResult(
      context,
      exerciseId: 'tap',
      score: score,
      durationSec: durationSeconds,
      title: '${findExercise('tap')!.title}完成',
      scoreText: findExercise('tap')!.formatScore(score),
      details: <String>[
        '平均 CPS：${averageCps.toStringAsFixed(1)} 次/秒',
        '峰值 CPS：$peak 次/秒',
      ],
      onRetry: _start,
    );
  }

  double get _currentCps {
    final int ms = _stopwatch?.elapsedMilliseconds ?? 0;
    if (ms <= 0) return 0;
    return _taps / (ms / 1000);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('极限点击')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            Responsive.horizontalPadding(context),
            8,
            Responsive.horizontalPadding(context),
            28,
          ),
          child: Column(
            children: <Widget>[
              TrainingIntro(
                icon: Icons.touch_app_rounded,
                color: AppTheme.tap,
                title: '规则：10 秒内点得越多越好',
                description:
                    '点击中间的圆形按钮，统计总点击数与每秒点击频率（CPS）。'
                    '先点「开始」才计时，10 秒内尽可能多点屏幕；未开始时点击不计入。',
              ),
              SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '剩余时间',
                    style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  Countdown(seconds: _remaining, color: AppTheme.tap),
                ],
              ),
              SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _remaining / durationSeconds,
                  minHeight: 8,
                  backgroundColor: AppTheme.divider,
                  color: AppTheme.tap,
                ),
              ),
              SizedBox(height: 26),
              GestureDetector(
                onTap: _onTap,
                child: Container(
                  width: Responsive.scale(context, 220),
                  height: Responsive.scale(context, 220),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _running ? AppTheme.tint(AppTheme.tap) : Color(0xFFEDEFF6),
                    border: Border.all(
                      color: _running ? AppTheme.tap : AppTheme.divider,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        Icons.touch_app_rounded,
                        size: 48,
                        color: _running ? AppTheme.tap : AppTheme.textSecondary,
                      ),
                      SizedBox(height: 6),
                      Text(
                        '$_taps',
                        style: TextStyle(
                          fontSize: 46,
                          fontWeight: FontWeight.w800,
                          color: _running ? AppTheme.tap : AppTheme.textSecondary,
                        ),
                      ),
                      Text(
                        '次点击',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    '当前 CPS ${_currentCps.toStringAsFixed(1)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 22),
              if (!_running)
                ActionButton(
                  label: '开始 10 秒挑战',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.tap,
                  onPressed: _start,
                )
              else
                TrainingControls(
                  paused: _paused,
                  color: AppTheme.tap,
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
