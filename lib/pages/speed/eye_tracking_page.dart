import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 眼动追踪：引导点沿轨迹移动，眼睛跟住不回跳。
class EyeTrackingPage extends StatefulWidget {
  EyeTrackingPage({super.key});

  @override
  State<EyeTrackingPage> createState() => _EyeTrackingPageState();
}

enum _TrackMode { sweep, circle, snake, figure8, textH, textV }

/// 是否需要把闭合轨迹（画圈/8字）限幅成居中正方形。
/// 只在「画布够宽且明显扁」时触发——典型是 12.6 寸平板横屏训练区（约 900×420）。
/// 手机画布（约 350×420，宽<高）和平板竖屏（接近正方形）都不限幅，
/// 保持原有的铺满椭圆，避免把手机画圈压成小正方形。
bool needsLoopLimit(Size size) =>
    size.width >= 600 && size.width / size.height >= 1.3;

/// 限时训练区边长：取画布短边，上限 440dp。
double eyeLoopArenaSide(Size size) =>
    min(min(size.width, size.height), 440.0);

/// 光点放大系数：以手机基准轨迹边长 350 为 1.0，随实际轨迹边长放大，上限 1.6。
/// 和 [eyeLoopArenaSide] 用同一基准，保证光点相对轨迹的比例恒定。
double eyeDotScale(Size size) =>
    (eyeLoopArenaSide(size) / 350).clamp(1.0, 1.6);

class _EyeDotPainter extends CustomPainter {
  _EyeDotPainter({
    required this.mode,
    required this.progress,
    required this.dotColor,
    required this.dotScale,
  });

  final _TrackMode mode;
  final double progress;
  final Color dotColor;

  /// 平板上光点/轨迹线按比例放大，避免在大画布上显得小、发虚。
  final double dotScale;

  static const double _pad = 14; // 轨迹离画布边缘的距离（尽量铺满）
  static const List<String> _textRows = <String>[
    '阅读时眼睛沿字行平稳前移',
    '每行只扫一遍不要往回看',
    '视幅越宽每次落点见得越多',
    '把目光交给引导点跟着走',
    '读到行末自然换行继续向下',
    '速度来自稳定而不是用力',
  ];
  static const int _snakeRows = 4;
  static const double _snakeVerticalWeight =
      2.5; // 垂直换行的"时间权重"，越大换行越慢越好跟
  /// 画圈/8字训练区：仅宽屏明显扁时居中限幅成正方形（平板横屏），
  /// 手机/平板竖屏直接用满画布画椭圆——保持原有铺满行为。
  /// 扫视/蛇形/文字始终用满画布。
  Rect _loopArena(Size size) {
    if (!needsLoopLimit(size)) {
      return Rect.fromLTWH(0, 0, size.width, size.height);
    }
    final double side = eyeLoopArenaSide(size);
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: side,
      height: side,
    );
  }

  Paint get _trackPaint => Paint()
    ..color = AppTheme.divider
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8 * dotScale;

  /// 蛇形折线顶点：横向行 + 行间垂直连接。
  /// 轨迹绘制与光点定位共用这一组点，保证光点严格压在线上。
  List<Offset> _snakePoints(Size size) {
    final double w = size.width;
    final double h = size.height;
    final double stepY = (h - 2 * _pad) / (_snakeRows - 1);
    final List<Offset> pts = <Offset>[];
    for (int i = 0; i < _snakeRows; i++) {
      final double y = _pad + stepY * i;
      final bool leftToRight = i.isEven;
      final double startX = leftToRight ? _pad : w - _pad;
      final double endX = leftToRight ? w - _pad : _pad;
      if (i == 0) pts.add(Offset(startX, y));
      pts.add(Offset(endX, y));
      if (i < _snakeRows - 1) {
        // 垂直连接：x 不变，y 走到下一行
        pts.add(Offset(endX, _pad + stepY * (i + 1)));
      }
    }
    return pts;
  }

  /// 单段"时间权重"：垂直换行段按 [_snakeVerticalWeight] 放慢。
  double _segWeight(Offset a, Offset b) {
    final double len = (b - a).distance;
    return a.dx == b.dx ? len * _snakeVerticalWeight : len;
  }

  /// 画8字（∞）：Gerono 双纽线解析式。
  /// x = cosθ，y = sinθ·cosθ（振幅 ×2 铺满高度），θ=2πt。
  /// 光点定位与轨迹采样共用此式，保证严格压在线上。
  Offset _figure8Offset(Size size, double t) {
    final Rect arena = _loopArena(size);
    final double theta = 2 * pi * t.clamp(0.0, 1.0);
    final double rx = arena.width / 2 - _pad;
    final double ry = arena.height / 2 - _pad;
    return Offset(
      arena.center.dx + rx * cos(theta),
      arena.center.dy + 2 * ry * sin(theta) * cos(theta),
    );
  }

  /// 把 t∈[0,1] 映射到折线上的点：按权重匀速推进，位置全程连续。
  Offset _pointOnPolyline(List<Offset> pts, double t) {
    double total = 0;
    for (int i = 0; i < pts.length - 1; i++) {
      total += _segWeight(pts[i], pts[i + 1]);
    }
    double s = t.clamp(0.0, 1.0) * total;
    for (int i = 0; i < pts.length - 1; i++) {
      final Offset a = pts[i];
      final Offset b = pts[i + 1];
      final double weight = _segWeight(a, b);
      if (s <= weight || i == pts.length - 2) {
        final double f = weight == 0 ? 0.0 : (s / weight).clamp(0.0, 1.0);
        return Offset.lerp(a, b, f)!;
      }
      s -= weight;
    }
    return pts.last;
  }

  /// 文字轨道：6 行真实文本铺满训练区，引导光点沿中间行/列移动。
  /// 用 TextPainter 绘制（随画布尺寸自适应字号），行/列虚线提示扫视路径。
  void _drawTextTracks(Canvas canvas, Size size) {
    final double rowH = (size.height - 2 * _pad) / _textRows.length;
    final double baseFont = rowH.clamp(14.0, 30.0) * 0.62;
    final double maxWidth = size.width - 2 * _pad;
    final Color textColor = AppTheme.textSecondary.withOpacity(0.75);

    for (int i = 0; i < _textRows.length; i++) {
      final String line = _textRows[i];
      // 先按自然宽度量一遍：放不下就按比例缩字号，保证整行单行显示。
      // 这样不会出现「上一行 3 个字、下一行 1 个字」的参差折行。
      TextPainter tp = TextPainter(
        text: TextSpan(
          text: line,
          style: TextStyle(fontSize: baseFont, color: textColor, height: 1.0),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      if (tp.width > maxWidth && tp.width > 0) {
        final double scaled = baseFont * maxWidth / tp.width;
        tp = TextPainter(
          text: TextSpan(
            text: line,
            style: TextStyle(
              fontSize: scaled.clamp(10.0, baseFont),
              color: textColor,
              height: 1.0,
            ),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();
      }
      // 每行水平居中，视觉上形成整齐的文本块。
      final double dx = _pad + (maxWidth - tp.width) / 2;
      tp.paint(canvas, Offset(dx, _textY(size, i) - tp.height / 2));
    }

    // 扫视引导线（虚线）：横向=中间行整行，纵向=中间列贯穿
    final Paint guide = Paint()
      ..color = AppTheme.eye.withOpacity(0.35)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    if (mode == _TrackMode.textH) {
      final double y = _textY(size, 2);
      for (double x = _pad; x < size.width - _pad; x += 16) {
        canvas.drawLine(
          Offset(x, y),
          Offset(min(x + 8, size.width - _pad), y),
          guide,
        );
      }
    } else {
      final double x = _textX(size, 2);
      for (double y = _pad; y < size.height - _pad; y += 16) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x, min(y + 8, size.height - _pad)),
          guide,
        );
      }
    }
  }

  /// 光点在画布上的坐标——与轨迹线用同一套坐标系，保证严格压在线上。
  Offset _dotOffset(Size size) {
    final double w = size.width;
    final double h = size.height;
    final double t = progress.clamp(0.0, 1.0);
    final double spanX = w - 2 * _pad;
    switch (mode) {
      case _TrackMode.sweep:
        return Offset(_pad + spanX * t, h / 2);
      case _TrackMode.circle:
        final Rect arena = _loopArena(size);
        final double angle = 2 * pi * t - pi / 2;
        return Offset(
          arena.center.dx + (arena.width / 2 - _pad) * cos(angle),
          arena.center.dy + (arena.height / 2 - _pad) * sin(angle),
        );
      case _TrackMode.snake:
        return _pointOnPolyline(_snakePoints(size), t);
      case _TrackMode.figure8:
        return _figure8Offset(size, t);
      case _TrackMode.textH:
        // 文字横向：沿第 3 行（中间行）从左到右扫视
        return Offset(_pad + spanX * t, _textY(size, 2));
      case _TrackMode.textV:
        // 文字纵向：沿第 3 列从上到下扫视
        return Offset(_textX(size, 2), _pad + (h - 2 * _pad) * t);
    }
  }

  static double _textY(Size size, int row) {
    final double rowH = (size.height - 2 * _pad) / _textRows.length;
    return _pad + rowH * (row + 0.5);
  }

  static double _textX(Size size, int col) {
    final double colW = (size.width - 2 * _pad) / 5;
    return _pad + colW * (col + 0.5);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // —— 轨迹 ——
    switch (mode) {
      case _TrackMode.sweep:
        canvas.drawLine(
          Offset(_pad, h / 2),
          Offset(w - _pad, h / 2),
          _trackPaint,
        );
        break;
      case _TrackMode.circle:
        final Rect arena = _loopArena(size);
        canvas.drawOval(
          Rect.fromLTWH(
            arena.left + _pad,
            arena.top + _pad,
            arena.width - 2 * _pad,
            arena.height - 2 * _pad,
          ),
          _trackPaint,
        );
        break;
      case _TrackMode.snake:
        final List<Offset> pts = _snakePoints(size);
        final Path path = Path()..moveTo(pts.first.dx, pts.first.dy);
        for (int i = 1; i < pts.length; i++) {
          path.lineTo(pts[i].dx, pts[i].dy);
        }
        canvas.drawPath(path, _trackPaint);
        break;
      case _TrackMode.figure8:
        const int samples = 240;
        final Path path = Path();
        for (int i = 0; i <= samples; i++) {
          final Offset o = _figure8Offset(size, i / samples);
          if (i == 0) {
            path.moveTo(o.dx, o.dy);
          } else {
            path.lineTo(o.dx, o.dy);
          }
        }
        canvas.drawPath(path, _trackPaint);
        break;
      case _TrackMode.textH:
      case _TrackMode.textV:
        _drawTextTracks(canvas, size);
        break;
    }

    // —— 光点：实心圆 + 柔光晕，不用 boxShadow，运动时依然清晰 ——
    // 所有半径按 dotScale 放大：平板上轨迹限幅后，光点也要同步放大才看得清。
    final Offset p = _dotOffset(size);
    canvas.drawCircle(p, 22 * dotScale, Paint()..color = dotColor.withOpacity(0.14));
    canvas.drawCircle(p, 15 * dotScale, Paint()..color = dotColor.withOpacity(0.24));
    canvas.drawCircle(p, 10 * dotScale, Paint()..color = dotColor);
    canvas.drawCircle(
      p,
      10 * dotScale,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * dotScale,
    );
    canvas.drawCircle(
      p + Offset(-2.5 * dotScale, -2.5 * dotScale),
      3.2 * dotScale,
      Paint()..color = Colors.white.withOpacity(0.92),
    );
  }

  @override
  bool shouldRepaint(covariant _EyeDotPainter oldDelegate) {
    return oldDelegate.mode != mode ||
        oldDelegate.progress != progress ||
        oldDelegate.dotColor != dotColor ||
        oldDelegate.dotScale != dotScale;
  }
}

class _EyeTrackingPageState extends State<EyeTrackingPage>
    with SingleTickerProviderStateMixin {
  static const int _lapsPerDirection = 12; // 画圈/8字：同向连续圈数（10~20 区间取 12）
  static List<String> _levelLabels = <String>['慢', '中', '快'];
  static List<int> _secondsPerCycle = <int>[4, 3, 2];
  static List<String> _modeLabels = <String>[
    '左右扫视',
    '画圈',
    '蛇形',
    '画8字',
    '文字横移',
    '文字纵移',
  ];

  late AnimationController _controller;
  _TrackMode _mode = _TrackMode.sweep;
  int _level = 0;
  int _cycles = 0;
  int _targetCycles = 8; // sweep/蛇形 8 趟；画圈/8字见 _start
  int _dirLaps = 0; // 当前方向已跑圈数（画圈/8字用）
  bool _running = false;
  bool _finished = false;
  bool _paused = false;
  bool _forwardOnResume = true; // 暂停时记录方向，恢复后沿原方向继续

  /// 重置 / 续圈时，`forward(from: 0)` 会把 value 从 1 直接设为 0，
  /// 这在 AnimationController 内部会**同步**触发 dismissed 回调，
  /// 造成 _onStatus 重入递归、圈数瞬间暴涨到目标值。
  /// 用该标记把这类「人为重置」引发的回调屏蔽掉。
  bool _suppressStatus = false;

  /// 画圈/8字：闭合曲线，连续同向多圈再换向。
  bool get _isLoopMode =>
      _mode == _TrackMode.circle || _mode == _TrackMode.figure8;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: _secondsPerCycle[_level]),
    )..addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (_suppressStatus || !_running || _paused || !mounted) return;
    final bool forwardLap = status == AnimationStatus.completed;
    final bool backwardLap = status == AnimationStatus.dismissed;
    if (!forwardLap && !backwardLap) return;

    // loop 模式正反每趟都计数；sweep/蛇形只算正向趟（一次往返=1 趟）。
    final bool count = forwardLap || _isLoopMode;
    if (count) {
      _cycles++;
      if (_cycles >= _targetCycles) {
        _finish();
        return;
      }
    }

    // 人为重置 value（from:0 / from:1）期间屏蔽回调，避免重入。
    _suppressStatus = true;
    if (_isLoopMode) {
      // 画圈/8字：同一方向连续跑满 [_lapsPerDirection] 圈才换向。
      if (_dirLaps + 1 >= _lapsPerDirection) {
        _dirLaps = 0;
        if (forwardLap) {
          _controller.reverse();
        } else {
          _controller.forward(from: 0);
        }
      } else {
        _dirLaps++;
        // 闭合曲线 t=0 与 t=1 是同一点，从起点重跑同向无跳变。
        if (forwardLap) {
          _controller.forward(from: 0);
        } else {
          _controller.reverse(from: 1);
        }
      }
    } else if (backwardLap) {
      if (_mode == _TrackMode.snake) {
        // 蛇形每轮走到头后从头再来，用 forward 重置轨迹。
        _controller.forward(from: 0);
      } else {
        _controller.forward();
      }
    } else {
      _controller.reverse();
    }
    _suppressStatus = false;

    if (count) setState(() {});
  }

  void _setLevel(int index) {
    if (_running) return;
    setState(() {
      _level = index;
      _controller.duration = Duration(seconds: _secondsPerCycle[index]);
    });
  }

  void _setMode(int index) {
    if (_running) return;
    setState(() => _mode = _TrackMode.values[index]);
  }

  void _start() {
    // 重置期间屏蔽 status 回调：reset() 会把 value 归零并触发 dismissed，
    // 若不屏蔽会误进 _onStatus 把圈数提前加掉（这正是「再来一次没反应/立刻完成」的根因）。
    _suppressStatus = true;
    _controller.stop();
    _controller.reset();
    _cycles = 0;
    _dirLaps = 0;
    // 画圈/8字正反各一组（共 24 圈）；其余模式 8 趟往返。
    _targetCycles = _isLoopMode ? _lapsPerDirection * 2 : 8;
    _finished = false;
    _paused = false;
    _forwardOnResume = true;
    _controller.duration = Duration(seconds: _secondsPerCycle[_level]);
    _running = true;
    _suppressStatus = false;
    _controller.forward();
    setState(() {});
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _forwardOnResume = _controller.status != AnimationStatus.reverse;
      _controller.stop();
    } else if (_forwardOnResume) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  Future<void> _finish() async {
    _running = false;
    _paused = false;
    _controller.stop();
    setState(() => _finished = true);

    final double score = (_level + 1).toDouble();
    await submitTrainingResult(
      context,
      exerciseId: 'eye_tracking',
      score: score,
      // 闭合轨迹每圈单程；扫视/蛇形一次往返是两趟，时长要×2。
      durationSec: _isLoopMode
          ? _targetCycles * _secondsPerCycle[_level]
          : _targetCycles * _secondsPerCycle[_level] * 2,
      title: '眼动追踪完成',
      scoreText: '${_levelLabels[_level]}档',
      details: <String>[
        '轨迹：${_modeLabels[_mode.index]}',
        _isLoopMode
            ? '正向 $_lapsPerDirection 圈 + 反向 $_lapsPerDirection 圈 · 每圈 ${_secondsPerCycle[_level]} 秒'
            : '完成 $_targetCycles 次循环 · 每趟 ${_secondsPerCycle[_level]} 秒',
        '头不动，眼睛全程跟住引导点',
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
      appBar: AppBar(title: Text('眼动追踪')),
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
                icon: Icons.remove_red_eye_rounded,
                color: AppTheme.eye,
                title: '目标：眼睛跟住，不回跳',
                description:
                    '头不动，只用眼睛跟住引导点。想回跳时忍住——回读是最隐蔽的速度杀手。',
              ),
              SizedBox(height: 18),
              Text(
                '移动轨迹',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 8),
              LevelSelector(
                labels: _modeLabels,
                selected: _mode.index,
                color: AppTheme.eye,
                onChanged: _setMode,
              ),
              SizedBox(height: 14),
              Text(
                '速度档位',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 8),
              LevelSelector(
                labels: _levelLabels,
                selected: _level,
                color: AppTheme.eye,
                onChanged: _setLevel,
              ),
              SizedBox(height: 16),
              Expanded(
                child: Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (BuildContext context, Widget? child) {
                      return Stack(
                        children: <Widget>[
                          Positioned.fill(
                            child: LayoutBuilder(
                              builder: (BuildContext context, BoxConstraints c) {
                                // 光点随训练区尺寸放大：平板短边大就放大，手机维持原样。
                                return CustomPaint(
                                  painter: _EyeDotPainter(
                                    mode: _mode,
                                    progress: _controller.value,
                                    dotColor: AppTheme.reaction,
                                    dotScale: eyeDotScale(
                                      Size(c.maxWidth, c.maxHeight),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '完成循环',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  Text(
                    '$_cycles / $_targetCycles',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.eye,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _cycles / _targetCycles,
                  minHeight: 8,
                  backgroundColor: AppTheme.divider,
                  color: AppTheme.eye,
                ),
              ),
              SizedBox(height: 18),
              if (!_running)
                ActionButton(
                  label: _finished ? '再来一次' : '开始追踪',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.eye,
                  onPressed: _start,
                )
              else
                TrainingControls(
                  paused: _paused,
                  color: AppTheme.eye,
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
