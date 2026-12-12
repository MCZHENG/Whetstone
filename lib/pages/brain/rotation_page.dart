import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 心理旋转：两个方格图形，右边可能被旋转过（能重合）也可能是镜像（不能）。
/// 只许旋转，不许翻转。共 10 题。
class RotationPage extends StatefulWidget {
  RotationPage({super.key});

  @override
  State<RotationPage> createState() => _RotationPageState();
}

typedef Shape = Set<Point<int>>;

class _RotationPageState extends State<RotationPage> {
  static int totalQuestions = 10;
  final Random _random = Random();

  bool _running = false;
  int _question = 0;
  int _correct = 0;
  bool _mirrored = false;
  Shape _target = <Point<int>>{};
  Shape _comparison = <Point<int>>{};
  int _targetRows = 0;
  int _targetCols = 0;
  int _compRows = 0;
  int _compCols = 0;
  Stopwatch _stopwatch = Stopwatch();
  final List<int> _times = <int>[];

  @override
  void dispose() {
    super.dispose();
  }

  // —— 图形几何 ——
  Shape _normalize(Shape shape) {
    final int minR =
        shape.map((Point<int> p) => p.y).reduce(min);
    final int minC =
        shape.map((Point<int> p) => p.x).reduce(min);
    return shape
        .map((Point<int> p) => Point<int>(p.x - minC, p.y - minR))
        .toSet();
  }

  Shape _rotate90(Shape shape) {
    // 顺时针 90°：列 x、行 y → 新列 = rows-1-y，新行 = x。
    final Shape n = _normalize(shape);
    final int rows = n.map((Point<int> p) => p.y).reduce(max) + 1;
    return n
        .map((Point<int> p) => Point<int>(rows - 1 - p.y, p.x))
        .toSet();
  }

  Shape _mirror(Shape shape) {
    final int maxC = shape.map((Point<int> p) => p.x).reduce(max);
    return shape
        .map((Point<int> p) => Point<int>(maxC - p.x, p.y))
        .toSet();
  }

  bool _isAsymmetric(Shape shape) {
    final Shape r1 = _normalize(_rotate90(_normalize(shape)));
    final Shape r2 =
        _normalize(_rotate90(_rotate90(_normalize(shape))));
    final Shape m = _normalize(_mirror(_normalize(shape)));
    return _normalize(shape).length > 2 &&
        r1.toString() != _normalize(shape).toString() &&
        r2.toString() != _normalize(shape).toString() &&
        m.toString() != _normalize(shape).toString();
  }

  Shape _generateShape() {
    while (true) {
      // 在 4×4 内随机游走生成 6 格连通图形。
      final Set<Point<int>> cells = <Point<int>>{Point<int>(1, 1)};
      int guard = 0;
      while (cells.length < 6 && guard < 100) {
        guard++;
        final Point<int> seed = cells
            .elementAt(_random.nextInt(cells.length));
        final List<Point<int>> dirs = <Point<int>>[
          Point<int>(1, 0),
          Point<int>(-1, 0),
          Point<int>(0, 1),
          Point<int>(0, -1),
        ];
        final Point<int> d = dirs[_random.nextInt(dirs.length)];
        final int nx = seed.x + d.x;
        final int ny = seed.y + d.y;
        if (nx >= 0 && nx < 4 && ny >= 0 && ny < 4) {
          cells.add(Point<int>(nx, ny));
        }
      }
      if (_isAsymmetric(cells)) {
        return _normalize(cells);
      }
    }
  }

  void _start() {
    setState(() {
      _running = true;
      _question = 0;
      _correct = 0;
      _times.clear();
    });
    _nextQuestion();
  }

  void _nextQuestion() {
    final Shape target = _generateShape();
    _mirrored = _random.nextBool();
    final int rotations = 1 + _random.nextInt(3); // 90/180/270
    Shape comparison = _normalize(target);
    for (int i = 0; i < rotations; i++) {
      comparison = _rotate90(_normalize(comparison));
    }
    if (_mirrored) {
      comparison = _mirror(_normalize(comparison));
    }
    comparison = _normalize(comparison);

    setState(() {
      _target = _normalize(target);
      _comparison = comparison;
      _targetRows = _target.map((Point<int> p) => p.y).reduce(max) + 1;
      _targetCols = _target.map((Point<int> p) => p.x).reduce(max) + 1;
      _compRows = _comparison.map((Point<int> p) => p.y).reduce(max) + 1;
      _compCols = _comparison.map((Point<int> p) => p.x).reduce(max) + 1;
      _question++;
    });
    _stopwatch = Stopwatch()..start();
  }

  void _answer(bool canOverlap) {
    if (!_running) return;
    final bool right = canOverlap != _mirrored;
    if (right) _correct++;
    _times.add(_stopwatch.elapsedMilliseconds);

    if (_question >= totalQuestions) {
      _finish();
      return;
    }
    _nextQuestion();
  }

  Future<void> _finish() async {
    setState(() => _running = false);
    final double avg = _times.isEmpty
        ? 0
        : _times.reduce((int a, int b) => a + b) / _times.length;
    // 每题用时已逐题记录，累加即为本次训练的实际时长。
    final int measuredMs = _times.fold<int>(0, (int a, int b) => a + b);
    final int durationSec = measuredMs > 0
        ? (measuredMs / 1000).round()
        : totalQuestions * 2;

    await submitTrainingResult(
      context,
      exerciseId: 'rotation',
      score: _correct.toDouble(),
      accuracy: _correct / totalQuestions * 100,
      durationSec: durationSec,
      title: '心理旋转完成',
      scoreText: '$_correct / $totalQuestions 题正确',
      details: <String>[
        '平均每题 ${avg.round()} ms',
        '镜像过的永远不能只靠旋转重合',
        '空间能力中可训练性较好的任务，在脑子里转一转再答',
      ],
      onRetry: _start,
    );
  }

  void _reset() {
    setState(() {
      _running = false;
      _question = 0;
      _correct = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('心理旋转')),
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
                icon: Icons.rotate_right_rounded,
                color: AppTheme.rotation,
                title: '只许旋转，不许翻转',
                description:
                    '两个方格图形，右边的可能被旋转过、也可能被镜像过。只靠旋转能重合选「能」，镜像过的永远不能。共 10 题。',
              ),
              SizedBox(height: 18),
              Container(
                padding: EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: _running
                    ? Column(
                        children: <Widget>[
                          Text(
                            '第 $_question / $totalQuestions 题 · 正确 $_correct',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          SizedBox(height: 14),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceEvenly,
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  children: <Widget>[
                                    Text(
                                      '图形 A',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    SizedBox(height: 8),
                                    _shapeView(
                                      _target,
                                      _targetRows,
                                      _targetCols,
                                      AppTheme.rotation,
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                child: Icon(
                                  Icons.compare_arrows_rounded,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  children: <Widget>[
                                    Text(
                                      '图形 B',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    SizedBox(height: 8),
                                    _shapeView(
                                      _comparison,
                                      _compRows,
                                      _compCols,
                                      AppTheme.saccade,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                    : Center(
                        child: Text(
                          _question > 0
                              ? '上一轮：$_correct / $totalQuestions 正确'
                              : '点「开始」出题',
                          style: TextStyle(
                            fontSize: 15,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
              ),
              SizedBox(height: 18),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _running
                          ? () => _answer(true)
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.rotation,
                        foregroundColor: Colors.white,
                        minimumSize: Size(0, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: Icon(Icons.check_rounded),
                      label: Text('能重合'),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _running
                          ? () => _answer(false)
                          : null,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: AppTheme.saccade,
                          width: 1.4,
                        ),
                        minimumSize: Size(0, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: Icon(Icons.close_rounded),
                      label: Text(
                        '不能',
                        style: TextStyle(
                          color: AppTheme.saccade,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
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
                        backgroundColor: AppTheme.rotation,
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

  Widget _shapeView(Shape shape, int rows, int cols, Color color) {
    return Container(
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.tint(color),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List<Widget>.generate(rows, (int r) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: List<Widget>.generate(cols, (int c) {
              final bool filled =
                  shape.contains(Point<int>(c, r));
              return Container(
                width: 18,
                height: 18,
                margin: EdgeInsets.all(1),
                decoration: BoxDecoration(
                  color: filled ? color : Colors.transparent,
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          );
        }),
      ),
    );
  }
}
