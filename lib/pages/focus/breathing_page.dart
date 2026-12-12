import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 4-7-8 呼吸节拍：吸气 4 秒、屏息 7 秒、呼气 8 秒。
class BreathingPage extends StatefulWidget {
  BreathingPage({super.key});

  @override
  State<BreathingPage> createState() => _BreathingPageState();
}

class _BreathingPageState extends State<BreathingPage> {
  static List<int> _phaseSeconds = <int>[4, 7, 8];
  static List<String> _phaseLabels = <String>['吸气', '屏息', '呼气'];
  static int _targetRounds = 4;

  Timer? _timer;
  int _phase = 0;
  int _remain = 4;
  int _rounds = 0;
  bool _running = false;
  bool _paused = false;
  bool _finished = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    _phase = 0;
    _remain = _phaseSeconds[0];
    _rounds = 0;
    _finished = false;
    _paused = false;
    _running = true;
    setState(() {});
    _tick();
  }

  void _tick() {
    _timer = Timer.periodic(Duration(seconds: 1), (Timer timer) {
      if (_paused) return;
      if (!mounted) return;
      setState(() => _remain--);
      if (_remain > 0) return;

      if (_phase < _phaseSeconds.length - 1) {
        setState(() {
          _phase++;
          _remain = _phaseSeconds[_phase];
        });
      } else {
        setState(() {
          _rounds++;
          _phase = 0;
          _remain = _phaseSeconds[0];
        });
        if (_rounds >= _targetRounds) {
          _finish();
        }
      }
    });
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

  Future<void> _finish() async {
    _timer?.cancel();
    setState(() {
      _running = false;
      _paused = false;
      _finished = true;
    });

    await submitTrainingResult(
      context,
      exerciseId: 'breathing',
      score: _targetRounds.toDouble(),
      title: '呼吸节拍完成',
      scoreText: '$_targetRounds 轮',
      details: <String>[
        '吸气 4 秒 · 屏息 7 秒 · 呼气 8 秒',
        '跟随圆环，不用自己数',
        '给大脑一个「进入状态」的信号',
      ],
      onRetry: _start,
      durationSec: _targetRounds * _phaseSeconds.reduce((int a, int b) => a + b),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double scale = _phase == 0
        ? 0.7 + 0.3 * (1 - _remain / 4)
        : (_phase == 1 ? 1.0 : 1.0 - 0.3 * (1 - _remain / 8));

    return Scaffold(
      appBar: AppBar(title: Text('呼吸节拍')),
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
                icon: Icons.air_rounded,
                color: AppTheme.breath,
                title: '目标：慢下来，进入状态',
                description:
                    '跟随圆环，吸气 4 秒、屏息 7 秒、呼气 8 秒，跑完 4 轮。不用自己数。',
              ),
              Spacer(),
              Center(
                child: AnimatedContainer(
                  duration: Duration(seconds: 1),
                  curve: Curves.easeInOut,
                  width: 170,
                  height: 170,
                  transform: Matrix4.diagonal3Values(scale, scale, 1),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.tint(AppTheme.breath),
                    border: Border.all(color: AppTheme.breath, width: 3),
                  ),
                  child: Center(
                    child: Text(
                      _finished ? '完成' : _phaseLabels[_phase],
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.breath,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 20),
              Center(
                child: Text(
                  _finished ? '4 轮完成' : '$_remain 秒',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  for (int i = 0; i < _targetRounds; i++)
                    Container(
                      width: 28,
                      height: 6,
                      margin: EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: i < _rounds
                            ? AppTheme.breath
                            : AppTheme.divider,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 24),
              if (!_running && !_paused && !_finished)
                ActionButton(
                  label: '开始呼吸',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.breath,
                  onPressed: _start,
                )
              else if (_finished)
                ActionButton(
                  label: '再来一次',
                  icon: Icons.refresh_rounded,
                  color: AppTheme.breath,
                  onPressed: _start,
                )
              else
                TrainingControls(
                  paused: _paused,
                  color: AppTheme.breath,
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
