import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

class _StroopColor {
  _StroopColor(this.label, this.color);

  final String label;
  final Color color;
}

/// 色词干扰：说出字的颜色，别读字的意思。
class StroopPage extends StatefulWidget {
  StroopPage({super.key});

  @override
  State<StroopPage> createState() => _StroopPageState();
}

class _StroopPageState extends State<StroopPage> {
  static List<_StroopColor> _colors = <_StroopColor>[
    _StroopColor('红', Color(0xFFE24B4A)),
    _StroopColor('蓝', Color(0xFF378ADD)),
    _StroopColor('绿', Color(0xFF1D9E75)),
    _StroopColor('黄', Color(0xFFBA7517)),
  ];
  static int _duration = 30;

  final Random _random = Random();
  Timer? _timer;
  int _wordIndex = 0;
  int _inkIndex = 0;
  int _remaining = _duration;
  int _correct = 0;
  int _wrong = 0;
  bool _running = false;
  bool _paused = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _generate() {
    setState(() {
      _wordIndex = _random.nextInt(_colors.length);
      do {
        _inkIndex = _random.nextInt(_colors.length);
      } while (_inkIndex == _wordIndex);
    });
  }

  void _start() {
    _paused = false;
    _correct = 0;
    _wrong = 0;
    _remaining = _duration;
    _running = true;
    _generate();
    setState(() {});
    _timer = Timer.periodic(Duration(seconds: 1), (Timer timer) {
      if (_paused) return;
      if (!mounted) return;
      setState(() => _remaining--);
      if (_remaining <= 0) _finish();
    });
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
  }

  void _answer(int index) {
    if (!_running || _paused) return;
    if (index == _inkIndex) {
      _correct++;
    } else {
      _wrong++;
    }
    _generate();
    setState(() {});
  }

  Future<void> _finish() async {
    _timer?.cancel();
    setState(() {
      _running = false;
      _paused = false;
    });

    await submitTrainingResult(
      context,
      exerciseId: 'stroop',
      score: _correct.toDouble(),
      title: '色词干扰完成',
      scoreText: '$_correct 题',
      details: <String>[
        '答对 $_correct 题，答错 $_wrong 题',
        '30 秒限时 · 说字的颜色，不读字的意思',
        '冲突拖慢你，练的是抑制自动化反应',
      ],
      onRetry: _start,
      accuracy: _correct + _wrong > 0
          ? _correct / (_correct + _wrong) * 100
          : 0.0,
      durationSec: _duration,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('色词干扰')),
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
                icon: Icons.palette_rounded,
                color: AppTheme.stroop,
                title: '目标是字「是什么颜色」',
                description:
                    '点下方颜色按钮作答，不是读字的意思。冲突会拖慢你——练的是抑制自动化反应。',
              ),
              SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Countdown(seconds: _remaining, color: AppTheme.stroop),
                  Text(
                    '对 $_correct · 错 $_wrong',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Container(
                height: 180,
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                alignment: Alignment.center,
                child: _running
                    ? Text(
                        _colors[_wordIndex].label,
                        style: TextStyle(
                          fontSize: 64,
                          fontWeight: FontWeight.w800,
                          color: _colors[_inkIndex].color,
                        ),
                      )
                    : Text(
                        '点「开始」作答',
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.textSecondary,
                        ),
                      ),
              ),
              Spacer(),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 3,
                children: _colors.asMap().entries.map<Widget>((MapEntry<int, _StroopColor> e) {
                  return FilledButton(
                    onPressed: _running && !_paused ? () => _answer(e.key) : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: e.value.color,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(e.value.label, style: TextStyle(fontSize: 16)),
                  );
                }).toList(),
              ),
              SizedBox(height: 16),
              if (!_running)
                ActionButton(
                  label: '开始 · 30 秒',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.stroop,
                  onPressed: _start,
                )
              else
                TrainingControls(
                  paused: _paused,
                  color: AppTheme.stroop,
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
