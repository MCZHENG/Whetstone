import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

enum _PursuitShape { line, circle, figure8 }

class _PursuitPainter extends CustomPainter {
  _PursuitPainter({required this.shape});

  final _PursuitShape shape;

  static final Paint _paint = Paint()
    ..color = AppTheme.divider
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    switch (shape) {
      case _PursuitShape.line:
        canvas.drawLine(Offset(16, h / 2), Offset(w - 16, h / 2), _paint);
        break;
      case _PursuitShape.circle:
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(w / 2, h / 2),
            width: w - 32,
            height: h * 0.84,
          ),
          _paint,
        );
        break;
      case _PursuitShape.figure8:
        final Path path = Path();
        for (int i = 0; i <= 120; i++) {
          final double t = i / 120 * 2 * pi;
          final double x = w / 2 + (w / 2 - 24) * sin(t);
          final double y = h / 2 + (h / 2 - 24) * sin(t) * cos(t);
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        canvas.drawPath(path, _paint);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _PursuitPainter old) => old.shape != shape;
}

/// 平滑追踪：头不动，眼睛跟住沿轨迹移动的光点。
class SmoothPursuitPage extends StatefulWidget {
  SmoothPursuitPage({super.key});

  @override
  State<SmoothPursuitPage> createState() => _SmoothPursuitPageState();
}

class _SmoothPursuitPageState extends State<SmoothPursuitPage>
    with SingleTickerProviderStateMixin {
  static List<String> _shapeLabels = <String>['直线', '画圈', '8 字'];
  static List<String> _speedLabels = <String>['慢', '中', '快'];
  static List<int> _secondsPerCycle = <int>[5, 4, 3];
  static int _targetCycles = 6;

  late AnimationController _controller;
  _PursuitShape _shape = _PursuitShape.line;
  int _speed = 0;
  int _cycles = 0;
  bool _running = false;
  bool _finished = false;
  bool _paused = false;

  /// 重置时 `reset()` 会把 value 归零并同步触发 dismissed，
  /// 不屏蔽会误进 _onStatus 多跑一次 forward（首圈时长也会用成旧值）。
  bool _suppressStatus = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: _secondsPerCycle[_speed]),
    )..addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (_suppressStatus || !_running || _paused || !mounted) return;
    if (status == AnimationStatus.completed) {
      setState(() => _cycles++);
      if (_cycles >= _targetCycles) {
        _finish();
      } else {
        _controller.reverse();
      }
    } else if (status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  void _start() {
    _suppressStatus = true;
    _controller.stop();
    _controller.reset();
    _cycles = 0;
    _finished = false;
    _paused = false;
    _controller.duration = Duration(seconds: _secondsPerCycle[_speed]);
    _running = true;
    _suppressStatus = false;
    _controller.forward();
    setState(() {});
  }

  void _stop() {
    _running = false;
    _controller.stop();
    setState(() {});
    _finish();
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _controller.stop();
    } else {
      _controller.forward();
    }
  }

  Offset _dotPosition(Size size) {
    final double t = _controller.value;
    final double w = size.width;
    final double h = size.height;
    switch (_shape) {
      case _PursuitShape.line:
        return Offset(16 + (w - 32) * t, h / 2);
      case _PursuitShape.circle:
        final double angle = 2 * pi * t - pi / 2;
        return Offset(
          w / 2 + (w / 2 - 20) * cos(angle),
          h / 2 + (h / 2 - 20) * sin(angle),
        );
      case _PursuitShape.figure8:
        final double a = 2 * pi * t;
        return Offset(
          w / 2 + (w / 2 - 24) * sin(a),
          h / 2 + (h / 2 - 24) * sin(a) * cos(a),
        );
    }
  }

  Future<void> _finish() async {
    _running = false;
    _paused = false;
    _controller.stop();
    setState(() => _finished = true);

    await submitTrainingResult(
      context,
      exerciseId: 'smooth_pursuit',
      score: _cycles.toDouble(),
      durationSec: _cycles * _secondsPerCycle[_speed] * 2,
      title: '平滑追踪完成',
      scoreText: '$_cycles 周期',
      details: <String>[
        '完成 $_cycles / 目标 $_targetCycles 周期',
        '轨迹：${_shapeLabels[_shape.index]} · ${_speedLabels[_speed]}档',
        '每趟 ${_secondsPerCycle[_speed]} 秒',
        '头保持不动，跟得住但略吃力才是有效强度',
      ],
      onRetry: _start,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('平滑追踪')),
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
                icon: Icons.rotate_right_rounded,
                color: AppTheme.smoothPursuit,
                title: '头不动，只用眼睛跟住光点',
                description:
                    '头保持不动，眼睛跟住沿轨迹移动的光点。跟得住但略吃力，才是有效强度。',
              ),
              SizedBox(height: 10),
              const SafetyNotice(),
              SizedBox(height: 16),
              LevelSelector(
                labels: _shapeLabels,
                selected: _shape.index,
                color: AppTheme.smoothPursuit,
                onChanged: (int i) {
                  if (_running) return;
                  setState(() => _shape = _PursuitShape.values[i]);
                },
              ),
              SizedBox(height: 12),
              LevelSelector(
                labels: _speedLabels,
                selected: _speed,
                color: AppTheme.smoothPursuit,
                onChanged: (int i) {
                  if (_running) return;
                  setState(() => _speed = i);
                },
              ),
              SizedBox(height: 18),
              Container(
                height: Responsive.scale(context, 260),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (BuildContext context, Widget? child) {
                    return LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints constraints) {
                        final Size size = Size(
                          constraints.maxWidth,
                          constraints.maxHeight,
                        );
                        final Offset dot = _dotPosition(size);
                        return Stack(
                          children: <Widget>[
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _PursuitPainter(shape: _shape),
                              ),
                            ),
                            Positioned(
                              left: dot.dx - 14,
                              top: dot.dy - 14,
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: AppTheme.smoothPursuit,
                                  shape: BoxShape.circle,
                                  boxShadow: <BoxShadow>[
                                    BoxShadow(
                                      color: AppTheme.tint(
                                        AppTheme.smoothPursuit,
                                      ),
                                      blurRadius: 18,
                                      spreadRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
              SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text('完成周期',
                      style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                  Text('$_cycles / $_targetCycles',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.smoothPursuit,
                      )),
                ],
              ),
              Spacer(),
              if (!_running)
                ActionButton(
                  label: _finished ? '再来一次' : '开始追踪',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.smoothPursuit,
                  onPressed: _start,
                )
              else
                TrainingControls(
                  paused: _paused,
                  color: AppTheme.smoothPursuit,
                  onTogglePause: _togglePause,
                  onStop: _stop,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
