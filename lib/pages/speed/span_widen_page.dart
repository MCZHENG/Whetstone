import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 视幅外扩：盯住中心点不动，八个方向的箭头每秒向外闪出一层，
/// 用余光覆盖全部箭头。参考精英特式视幅训练。
/// 一轮默认 3 分钟（自动结算），也可随时手动结束；外扩距离可选。
class SpanWidenPage extends StatefulWidget {
  SpanWidenPage({super.key});

  @override
  State<SpanWidenPage> createState() => _SpanWidenPageState();
}

class _SpanWidenPageState extends State<SpanWidenPage>
    with SingleTickerProviderStateMixin {
  // 外扩距离档位（cm 仅体现相对幅度，实际按屏幕可用空间比例映射）
  static const List<double> _distCm = <double>[3.5, 5.5, 7.5];
  static const List<String> _distLabels = <String>['近', '中', '远'];
  static const int _totalSeconds = 180; // 一轮 3 分钟
  static const int _layers = 4; // 每轮出现的箭头层数（每秒一层）

  // 动画周期 = 层数秒：每 1 秒从中心新生一层，各层匀速外扩、无停顿循环
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(seconds: _layers),
  );

  Timer? _timer;
  int _distIndex = 1; // 默认「中」
  bool _running = false;
  bool _paused = false;
  int _elapsed = 0; // 已训练秒数

  // M-13 字符版（可选，默认关闭，不影响已定稿的纯注视玩法）
  bool _charMode = false;
  bool _awaitAnswer = false;
  Map<int, String> _outerChars = <int, String>{};
  List<int> _answerOptions = <int>[];
  int _correctAnswers = 0;
  int _totalAnswers = 0;

  @override
  void initState() {
    super.initState();
    // 动画常驻循环：未开始时作为动态预览，训练时即外扩节奏
    _anim.repeat();
    _anim.addStatusListener(_onCycleEnd);
  }

  /// 每轮外扩结束（最外层已驻留 1 秒）时，字符版暂停并出题。
  void _onCycleEnd(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (!_running || _paused || !_charMode || !mounted) return;
    final int n = 2 + Random().nextInt(5); // 最外层 2~6 个字符
    final List<int> dirs = List<int>.generate(8, (int i) => i)..shuffle();
    _outerChars = <int, String>{
      for (final int d in dirs.take(n))
        d: 'ABCDEFGHJKLMNPQRSTUVWXYZ'[Random().nextInt(24)],
    };
    // 选项：正确答案 + 3 个邻近干扰项，去重后打乱
    final Set<int> opts = <int>{n};
    while (opts.length < 4) {
      opts.add(2 + Random().nextInt(5));
    }
    _answerOptions = opts.toList()..shuffle();
    _anim.stop();
    setState(() => _awaitAnswer = true);
  }

  void _answer(int value) {
    if (!_awaitAnswer) return;
    final bool correct = value == _outerChars.length;
    setState(() {
      _totalAnswers++;
      if (correct) _correctAnswers++;
      _awaitAnswer = false;
      _outerChars = <int, String>{};
    });
    _anim
      ..reset()
      ..repeat();
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _anim.stop();
    } else if (!_awaitAnswer) {
      _anim.repeat(); // 循环动画从当前进度继续
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  void _start() {
    _timer?.cancel(); // 连续点多几次「开始」也不会叠出多个计时器
    setState(() {
      _running = true;
      _paused = false;
      _elapsed = 0;
      _correctAnswers = 0;
      _totalAnswers = 0;
      _awaitAnswer = false;
      _outerChars = <int, String>{};
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (_paused || !mounted) return;
      setState(() => _elapsed++);
      if (_elapsed >= _totalSeconds) {
        _finish(auto: true);
      }
    });
  }

  Future<void> _finish({required bool auto}) async {
    if (!_running) return;
    _timer?.cancel();
    setState(() {
      _running = false;
      _paused = false;
      _awaitAnswer = false;
      _outerChars = <int, String>{};
    });
    if (!_anim.isAnimating) _anim.repeat();
    final int seconds = _elapsed;
    if (seconds < 1) return; // 刚开始就停，不结算

    final List<String> details = <String>[
      '外扩距离：${_distLabels[_distIndex]}（${_distCm[_distIndex].toStringAsFixed(1)} cm 档）',
      auto ? '完整坚持了 3 分钟' : '手动结束，用时 $seconds 秒',
      '全程盯住中心点，用余光覆盖四周的箭头',
    ];
    if (_charMode && _totalAnswers > 0) {
      details.insert(
        2,
        '字符辨认：答对 $_correctAnswers / $_totalAnswers 次（${(_correctAnswers / _totalAnswers * 100).round()}%）',
      );
    }
    await submitTrainingResult(
      context,
      exerciseId: 'span_widen',
      score: seconds.toDouble(),
      durationSec: seconds,
      title: auto ? '视幅外扩完成' : '视幅外扩结束',
      scoreText: '$seconds s',
      details: details,
      // 「再来一次」要真的重新开始，而不是清空后停在开始按钮上。
      onRetry: _start,
    );
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _paused = false;
      _elapsed = 0;
      _awaitAnswer = false;
      _outerChars = <int, String>{};
    });
    if (!_anim.isAnimating) _anim.repeat();
  }

  String get _remainingText {
    final int remain = max(_totalSeconds - _elapsed, 0);
    final int m = remain ~/ 60;
    final int s = remain % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('视幅外扩'),
        // 字符辨认开关放 AppBar，正文一行都不占，空间全部让给动图。
        actions: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                '字符',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              Switch(
                value: _charMode,
                activeColor: AppTheme.spanWiden,
                onChanged: _running
                    ? null
                    : (bool v) => setState(() => _charMode = v),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ],
      ),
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
              // 一行紧凑提示，替代大说明卡。
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.open_in_full_rounded,
                    size: 16,
                    color: AppTheme.spanWiden,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '盯住中心，余光铺满四周 · 每秒向外闪一层',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const SafetyNotice(message: '如有眩晕、恶心等不适，请立即停止并休息。'),
              if (!_running) ...<Widget>[
                const SizedBox(height: 10),
                // 距离选择（仅未开始时可选）
                Row(
                  children: List<Widget>.generate(_distCm.length, (int i) {
                    final bool selected = i == _distIndex;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: OutlinedButton(
                          onPressed: () => setState(() => _distIndex = i),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: selected
                                  ? AppTheme.spanWiden
                                  : AppTheme.divider,
                              width: selected ? 2 : 1,
                            ),
                            backgroundColor: selected
                                ? AppTheme.tint(AppTheme.spanWiden)
                                : Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: EdgeInsets.symmetric(vertical: 9),
                          ),
                          child: Text(
                            _distLabels[i],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: selected
                                  ? AppTheme.spanWiden
                                  : AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
              const SizedBox(height: 8),
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    // 剩余时间做成角标，不再单独占一行，把高度让给动图。
                    if (_running)
                      Positioned(
                        top: 10,
                        right: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.surface.withOpacity(0.92),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _remainingText,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.spanWiden,
                            ),
                          ),
                        ),
                      ),
                    LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints constraints) {
                        return _buildArena(constraints);
                      },
                    ),
                    if (_awaitAnswer)
                      Container(
                        color: AppTheme.surface.withOpacity(0.96),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              '最外圈有几个字母？',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 10,
                              alignment: WrapAlignment.center,
                              children: _answerOptions
                                  .map<Widget>(
                                    (int v) => SizedBox(
                                      width: 60,
                                      child: OutlinedButton(
                                        onPressed: () => _answer(v),
                                        style: OutlinedButton.styleFrom(
                                          side: BorderSide(
                                            color: AppTheme.spanWiden,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                        ),
                                        child: Text(
                                          '$v',
                                          style: TextStyle(
                                            fontSize: 18,
                                            color: AppTheme.spanWiden,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              '用余光数，别盯着看',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _running ? _elapsed / _totalSeconds : 0,
                  minHeight: 8,
                  backgroundColor: AppTheme.divider,
                  color: AppTheme.spanWiden,
                ),
              ),
              SizedBox(height: 16),
              if (!_running)
                ActionButton(
                  label: '开始训练（3 分钟）',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.spanWiden,
                  onPressed: _start,
                )
              else
                TrainingControls(
                  paused: _paused,
                  color: AppTheme.spanWiden,
                  onTogglePause: _togglePause,
                  onStop: () => _finish(auto: false),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 训练区：中心注视点 + 八方向箭头逐层闪现。
  /// 每秒在最外层闪出新的一层（不移动、不从中心生长）；
  /// 最后一层闪出后全部消失，再从第一层重新开始。
  Widget _buildArena(BoxConstraints constraints) {
    // 训练区强制正方形（取宽高较小值）：圆环半径只受 min(宽,高) 限制，
    // 扁矩形会白白浪费宽度、让环显得小；正方形能让环真正铺到左右边缘。
    final double side = min(constraints.maxWidth, constraints.maxHeight);
    // 与 _RaysPainter 同口径：6px 贴边空隙 + 箭头尖端外伸的预算（约 14px），
    // 保证最外层箭头尖端刚好贴住训练区边缘而不被裁剪。
    final double maxR = side / 2 - 20;
    // 三档：最外层都铺到边缘（近档略收），差异体现在第一层的位置——
    // 第一层越靠内，四层箭头摊得越开，外扩跨度越大。
    const List<double> outerRatio = <double>[0.92, 1.0, 1.0];
    const List<double> firstFracs = <double>[0.42, 0.20, 0.10];
    final double outerPx = maxR.clamp(60.0, 420.0) * outerRatio[_distIndex];
    final double firstFrac = firstFracs[_distIndex];

    return Center(
      child: SizedBox(
        width: side,
        height: side,
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: AnimatedBuilder(
        animation: _anim,
        builder: (BuildContext context, Widget? child) {
          // 每秒闪出一层：step 为本轮已闪出的层数（0 起）
          final int step = (_anim.value * _layers)
              .floor()
              .clamp(0, _layers - 1);

          return Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Positioned.fill(
                child: CustomPaint(
                  painter: _RaysPainter(
                    step: step,
                    layers: _layers,
                    outer: outerPx,
                    firstFrac: firstFrac,
                    color: AppTheme.spanWiden,
                    outerChars: _outerChars,
                  ),
                ),
              ),
              // 中心注视点（缩小后不再压住第一层箭头）
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppTheme.spanWiden,
                  shape: BoxShape.circle,
                ),
              ),
              if (!_running)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 10,
                  child: Text(
                    '选好距离，点「开始训练」',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
        ),
      ),
    );
  }
}

/// 放射状箭头环画笔：每一层是一圈朝外的短箭头（8 个方向）。
/// 层位置固定、不移动；每秒在最外层"闪"出新的一层，
/// 已出现的层留原处继续可见，形成由内向外逐层铺开的闪现效果。
class _RaysPainter extends CustomPainter {
  _RaysPainter({
    required this.step,
    required this.layers,
    required this.outer,
    required this.firstFrac,
    required this.color,
    this.outerChars = const <int, String>{},
  });

  final int step; // 本轮已闪出的最后一层下标（0 起）
  final int layers;
  final double outer; // 最外层半径（px）
  final double firstFrac; // 第一层出现的位置（由外扩档位决定）
  final Color color;
  final Map<int, String> outerChars; // 字符版：方向索引→字符（仅最外层显示）

  static const int _count = 8; // 辐射方向数：每 45° 一个
  static const double _inner = 16; // 起始半径（贴着缩小后的中心点）
  static const double _segLenMax = 30; // 每支箭头的线段长度上限（实际按层间距自适应）

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double maxR = min(size.width, size.height) / 2 - 12;
    final double outerR = min(outer, maxR);
    final double span = max(outerR - _inner, 10);
    final double lastFrac = layers > 1 ? 1.0 : firstFrac;
    // 层与层之间的径向间距。箭头长度最多占间距的 72%，
    // 在保证层间有空隙的前提下尽量把箭头做长、做醒目。
    final double layerGap =
        layers > 1 ? span * (1 - firstFrac) / (layers - 1) : span;
    final double segLen = min(_segLenMax, max(layerGap * 0.72, 8));
    final double headLen = (segLen * 0.45).clamp(5.0, 13.0);
    final double headW = (segLen * 0.30).clamp(4.0, 8.0);

    for (int k = 0; k <= step; k++) {
      // 各层的固定位置：第一层 firstFrac，最后一层 100%
      final double frac = layers > 1
          ? firstFrac + (lastFrac - firstFrac) * k / (layers - 1)
          : firstFrac;
      final double r = _inner + frac * span;
      // 新闪出的那层更亮更粗，已出现的层明显减弱，
      // 让「一秒跳出一层」的节奏看得清，而不是糊成一片。
      final bool isNew = k == step;
      final Color c = isNew ? color : color.withOpacity(0.55);

      final Paint linePaint = Paint()
        ..color = c
        ..strokeWidth = isNew ? 3.5 : 2.0
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final Paint headPaint = Paint()
        ..color = c
        ..style = PaintingStyle.fill;

      for (int i = 0; i < _count; i++) {
        final double angle = i * 2 * pi / _count;
        final Offset dir = Offset(cos(angle), sin(angle));
        // 箭头线段：起点在半径 r-segLen，终点在 r（箭头朝外）
        final double segStart = max(r - segLen, _inner * 0.5);
        final Offset start = center + dir * segStart;
        final Offset end = center + dir * r;
        canvas.drawLine(start, end, linePaint);

        final Offset perp = Offset(-dir.dy, dir.dx);
        final Offset tip = end + dir * headLen;
        final Path head = Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(end.dx + perp.dx * headW, end.dy + perp.dy * headW)
          ..lineTo(end.dx - perp.dx * headW, end.dy - perp.dy * headW)
          ..close();
        canvas.drawPath(head, headPaint);

        // 字符版：最外层选中方向画一个字母，用余光辨认
        if (k == layers - 1 && outerChars.containsKey(i)) {
          final TextPainter tp = TextPainter(
            text: TextSpan(
              text: outerChars[i],
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.spanWiden,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, center + dir * (r + 26) - Offset(tp.width / 2, tp.height / 2));
        }
      }
    }
  }

  @override
  bool shouldRepaint(_RaysPainter oldDelegate) =>
      oldDelegate.step != step ||
      oldDelegate.layers != layers ||
      oldDelegate.outer != outer ||
      oldDelegate.firstFrac != firstFrac ||
      oldDelegate.color != color ||
      oldDelegate.outerChars != outerChars;
}
