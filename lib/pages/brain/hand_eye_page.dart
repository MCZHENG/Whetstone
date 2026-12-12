import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/exercises.dart';
import '../../models/exercise.dart';
import '../../services/adaptive_service.dart';
import '../../services/sound_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 手眼协调训练 · 追光命中。
/// 核心区别于反应时/两点速读：靶标在靶场里移动/闪现，用户必须
/// 「点到靶标当前所在位置」才算命中，形成视觉锁定→手部定位→即时反馈闭环。
class HandEyePage extends StatefulWidget {
  HandEyePage({super.key});

  @override
  State<HandEyePage> createState() => _HandEyePageState();
}

/// 轨迹类型：定点 / 直线 / 折线变速 / 圆周 / 随机游走。
enum HandEyeTrack { fixed, line, zigzag, circle, wander }

/// 一档难度 configuration。所有参数都是纯数据，便于单测。
class HandEyeLevelConfig {
  const HandEyeLevelConfig({
    required this.track,
    required this.speed,
    required this.dwellMs,
    required this.decoys,
    required this.targetDiameter,
  });

  final HandEyeTrack track;
  final double speed; // 每秒归一化行程（相对靶场边长）
  final int dwellMs; // 定点档停留时长；移动档为靶标存活上限
  final int decoys; // 干扰靶数量
  final double targetDiameter; // 靶标基准直径（手机），随屏幕缩放

  /// 触控直径下限：Material 建议 ≥44dp，保证小靶标也点得到。
  double get minTouchDiameter => 44.0;
}

/// 5 档难度参数（对应设计稿 L1–L5）。speed 逐档增大、靶标逐档缩小。
const List<HandEyeLevelConfig> handEyeLevels = <HandEyeLevelConfig>[
  HandEyeLevelConfig(
    track: HandEyeTrack.fixed,
    speed: 0,
    dwellMs: 1200,
    decoys: 0,
    targetDiameter: 56,
  ),
  HandEyeLevelConfig(
    track: HandEyeTrack.line,
    speed: 0.28,
    dwellMs: 2600,
    decoys: 0,
    targetDiameter: 48,
  ),
  HandEyeLevelConfig(
    track: HandEyeTrack.zigzag,
    speed: 0.42,
    dwellMs: 2600,
    decoys: 0,
    targetDiameter: 42,
  ),
  HandEyeLevelConfig(
    track: HandEyeTrack.circle,
    speed: 0.55,
    dwellMs: 3000,
    decoys: 1,
    targetDiameter: 40,
  ),
  HandEyeLevelConfig(
    track: HandEyeTrack.wander,
    speed: 0.72,
    dwellMs: 3200,
    decoys: 2,
    targetDiameter: 38,
  ),
];

const List<String> handEyeLevelLabels = <String>[
  '定点',
  '直线',
  '折线',
  '圆周',
  '游走',
];

/// 一轮固定靶数。
const int handEyeTotalTargets = 20;

/// 靶标视觉直径下限：保证小屏上仍看得见，但不再一律抬到 44dp。
/// 旧实现把所有档位都 clamp 到 44dp，导致小屏上 L1–L5 尺寸完全相同、档位差异消失。
const double handEyeMinVisualDiameter = 26.0;

/// 靶标视觉直径：基准值随屏幕缩放，保留档位间的可感知差异。
/// 触控可点性不靠放大视觉，而靠 [handEyeHitTolerance] 的 44dp 触控兜底。
double handEyeTargetSize(HandEyeLevelConfig config, double scale) {
  return max(config.targetDiameter * scale, handEyeMinVisualDiameter);
}

/// 命中容差半径的兜底值：44dp 触控直径的一半。
const double handEyeMinTouchRadius = 22.0;

/// 命中容差半径：44dp 触控兜底，大靶按实际半径。
/// 与视觉直径解耦——小屏小靶仍点得到，同时保留各档视觉尺寸差异。
double handEyeHitTolerance(double targetDiameter) =>
    max(handEyeMinTouchRadius, targetDiameter / 2);

/// 靶场边长：手机上取满可用宽，平板横屏限幅 480，避免留白过大；
/// 恒不超过画布短边，保证靶标不跑出训练区。
double handEyeArenaSide(Size size) {
  final double shortSide = min(size.width, size.height);
  return min(shortSide, 480.0);
}

/// 靶标中心在靶场内的归一化坐标（0..1），供命中距离判定与绘制共用。
/// [progress] 0..1 为该靶存活进度，[phase] 为随机初相，[seed] 用于随机游走换方向。
Offset handEyeTargetPosition(
  HandEyeTrack track,
  double progress,
  double phase,
  double seed, {
  Size size = const Size(0, 0),
}) {
  final double p = progress.clamp(0.0, 1.0);
  switch (track) {
    case HandEyeTrack.fixed:
      // 定点档靶标不随时间移动，位置由 phase/seed 决定（spawn 时固定）。
      return Offset(0.15 + 0.7 * phase, 0.15 + 0.7 * seed);
    case HandEyeTrack.line:
      // 斜线往返：高度与两端 y 由本靶 phase/seed 决定，每靶斜率不同，
      // 无法把手指停在固定中线等靶撞上来。
      final double x = p < 0.5 ? p * 2 : 2 - p * 2;
      final double yTop = 0.2 + 0.25 * phase;
      final double yBottom = 0.55 + 0.25 * seed;
      return Offset(0.1 + 0.8 * x, yTop + (yBottom - yTop) * x);
    case HandEyeTrack.zigzag:
      // 折线段数 / 振幅 / 起始方向由本靶 phase/seed 决定，形状每靶重掷，
      // 消除固定四段锯齿的规律性；x 仍单调推进保证可追踪。
      final int segments = 3 + (phase * 3).round();
      final double amp = 0.18 + 0.22 * seed;
      final int seg = min(segments - 1, (p * segments).floor());
      final double local = p * segments - seg;
      final double dir = seg.isOdd ? -1.0 : 1.0;
      final double y = 0.5 + dir * amp * (1 - 2 * local);
      return Offset(0.1 + 0.8 * p, y);
    case HandEyeTrack.circle:
      // 椭圆 + 每靶随机圆心：角速度非匀速，无法靠固定节奏预判。
      // 圆心与半径限幅保证轨迹始终落在 0..1 区内。
      final double cx = 0.5 + 0.08 * (phase - 0.5) * 2;
      final double cy = 0.5 + 0.08 * (seed - 0.5) * 2;
      final double rx = 0.34;
      final double ry = 0.34;
      final double angle = 2 * pi * p + phase * 2 * pi;
      return Offset(
        (cx + rx * cos(angle)).clamp(0.0, 1.0),
        (cy + ry * sin(angle)).clamp(0.0, 1.0),
      );
    case HandEyeTrack.wander:
      // 随机游走：由 phase/seed 决定相位的双正弦叠加，方向每靶不同。
      final double a = phase * 2 * pi;
      final double b = seed * 2 * pi;
      final double x = 0.5 + 0.36 * sin(a + 2 * pi * p * 1.0) + 0.06 * sin(b + 6 * pi * p);
      final double y = 0.5 + 0.36 * cos(b + 2 * pi * p * 0.8) + 0.06 * cos(a + 4 * pi * p);
      return Offset(x.clamp(0.0, 1.0), y.clamp(0.0, 1.0));
  }
}

/// 归一化靶心 → 靶场像素坐标。
/// 绘制与命中判定必须共用此函数：早期绘制走 Align（中心落在 dx*(side-d)+d/2），
/// 判定走 dx*side，边缘靶相差约 0.4×直径，造成「点中却判误点」。
Offset handEyeTargetPixel(Offset normalized, double side) =>
    Offset(normalized.dx * side, normalized.dy * side);

/// 说明区 / 进度条 / 按钮等固定内容预留的垂直空间。
/// 靶场据此按视口高度限幅，避免手机上按钮被挤到首屏之外。
const double handEyeChromeReserved = 360.0;

/// 靶场最终边长：取基准值与「视口高度 - 预留空间」的较小者，
/// 下限 240dp 保证触控区不至于过小。
double handEyeFitArenaSide(double side, double viewportHeight) {
  final double available = viewportHeight - handEyeChromeReserved;
  if (available <= 0) return side;
  return min(side, max(240.0, available));
}

/// 命中判定：触点与靶心像素距离 ≤ 靶标半径 + 触控容差即命中。
bool handEyeIsHit({
  required Offset tap,
  required Offset targetCenter,
  required double targetDiameter,
}) {
  final double tolerance = handEyeHitTolerance(targetDiameter);
  return (tap - targetCenter).distance <= tolerance;
}

/// 命中率：命中 / (命中 + 漏击)，全程无判定时返回 0。
/// 误点不再进分母——否则手抖误点会被「拉低准确率」和「降低有效成绩」双重惩罚；
/// 误点改由连续误点判无效（[handEyeIsInvalid]）单独兜底。
double handEyeAccuracy({
  required int hits,
  required int misses,
}) {
  final int judged = hits + misses;
  return judged == 0 ? 0 : hits / judged * 100;
}

/// 是否判本轮无效：连续误点达到阈值（防乱点刷分）。
bool handEyeIsInvalid({required int consecutiveEmptyTaps, int threshold = 3}) {
  return consecutiveEmptyTaps >= threshold;
}

/// 有效成绩：命中数为原始分，乘命中率系数（双指标口径，越高越好）。
double handEyeEffectiveScore({required int hits, required double accuracy}) {
  return hits * (accuracy.clamp(0.0, 100.0) / 100.0);
}

/// 真实训练用时（秒）：墙钟经过时长扣除所有暂停段，而非按 dwell 估算。
/// [pausedAccumMs] 为已结束的暂停段累计；[pauseStartedAt] 为尚未结束的暂停段起点。
int handEyeDurationSec({
  required DateTime startedAt,
  required DateTime now,
  required int pausedAccumMs,
  DateTime? pauseStartedAt,
}) {
  int paused = pausedAccumMs < 0 ? 0 : pausedAccumMs;
  if (pauseStartedAt != null) {
    final int tail = now.difference(pauseStartedAt).inMilliseconds;
    if (tail > 0) paused += tail;
  }
  final int activeMs = now.difference(startedAt).inMilliseconds - paused;
  return activeMs <= 0 ? 0 : (activeMs / 1000).round();
}

class _HandEyePageState extends State<HandEyePage> {
  static const int minLevel = 1;
  static const int maxLevel = 5;

  final Random _random = Random();
  Timer? _ticker;
  DateTime? _lastTickAt;
  int _targetElapsedMs = 0;
  DateTime? _runStartedAt;
  DateTime? _pauseStartedAt;
  int _pausedAccumMs = 0;

  int _level = minLevel;
  int _targetIndex = 0;
  int _hits = 0;
  int _misses = 0;
  int _falseAlarms = 0;
  int _consecutiveEmpty = 0;
  bool _invalid = false;
  final List<int> _hitReactionMs = <int>[];

  Offset _target = const Offset(0.5, 0.5);
  double _phase = 0;
  double _seed = 0;
  final List<Offset> _decoys = <Offset>[];
  // 每个诱饵一对 (phase, seed)，与目标同轨迹、不同初相，同步移动。
  final List<Offset> _decoyPhases = <Offset>[];
  bool _running = false;
  bool _paused = false;
  bool _finished = false;

  HandEyeLevelConfig get _config => handEyeLevels[_level - 1];

  @override
  void initState() {
    super.initState();
    _loadLevel();
  }

  Future<void> _loadLevel() async {
    final int saved = await AdaptiveService.loadLevel(
      'hand_eye',
      minLevel: minLevel,
      maxLevel: maxLevel,
    );
    if (mounted) setState(() => _level = saved);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _start() {
    _ticker?.cancel();
    _targetIndex = 0;
    _hits = 0;
    _misses = 0;
    _falseAlarms = 0;
    _consecutiveEmpty = 0;
    _invalid = false;
    _hitReactionMs.clear();
    _running = true;
    _paused = false;
    _finished = false;
    _runStartedAt = DateTime.now();
    _pauseStartedAt = null;
    _pausedAccumMs = 0;
    setState(() {});
    _spawnTarget();
    _lastTickAt = DateTime.now();
    _ticker = Timer.periodic(const Duration(milliseconds: 16), (_) => _tick());
  }

  /// 生成新靶：随机初相与种子；移动档初相落在中段，避免一开始贴边。
  void _spawnTarget() {
    _phase = 0.15 + _random.nextDouble() * 0.7;
    _seed = _random.nextDouble();
    _decoys.clear();
    _decoyPhases.clear();
    for (int i = 0; i < _config.decoys; i++) {
      // 初相与目标错开至少 0.17，避免诱饵与目标长时间重叠导致无法区分。
      final double decoyPhase = (_phase + 0.17 + 0.33 * i) % 1.0;
      _decoyPhases.add(Offset(decoyPhase, _random.nextDouble()));
      _decoys.add(Offset.zero);
    }
    _targetElapsedMs = 0;
    _lastTickAt = DateTime.now();
    _updateTarget(0);
  }

  void _updateTarget(double progress) {
    final HandEyeLevelConfig cfg = _config;
    final Offset base = handEyeTargetPosition(
      cfg.track,
      progress,
      _phase,
      _seed,
    );
    setState(() {
      _target = base;
      // 诱饵与主靶同轨迹、同步推进，构成「同类干扰中锁定身份」的竞争。
      for (int i = 0; i < _decoyPhases.length && i < _decoys.length; i++) {
        final Offset ph = _decoyPhases[i];
        _decoys[i] =
            handEyeTargetPosition(cfg.track, progress, ph.dx, ph.dy);
      }
    });
  }

  void _tick() {
    if (!mounted) return;
    final DateTime now = DateTime.now();
    if (_paused || _lastTickAt == null) {
      // 暂停期间只推进基准时间，不累计进度，恢复后进度不跳变。
      _lastTickAt = now;
      return;
    }
    // 单帧增量钳制，避免切后台/掉帧导致进度突然跳跃。
    final int delta = (now.difference(_lastTickAt!).inMilliseconds).clamp(0, 100);
    _lastTickAt = now;
    _targetElapsedMs += delta;
    final double life = _targetElapsedMs / _config.dwellMs;
    if (life >= 1) {
      // 存活超时 → 漏击换靶（含定点档，避免不点就永久停留）。
      unawaited(SoundService.play(SoundKind.miss));
      _misses++;
      _consecutiveEmpty = 0;
      _nextTarget();
      return;
    }
    final double progress =
        _config.track == HandEyeTrack.fixed ? 0 : life.clamp(0.0, 1.0);
    _updateTarget(progress);
  }

  void _togglePause() {
    final DateTime now = DateTime.now();
    if (_paused) {
      // 恢复：把本次暂停段计入累计。
      if (_pauseStartedAt != null) {
        _pausedAccumMs += now.difference(_pauseStartedAt!).inMilliseconds;
        _pauseStartedAt = null;
      }
    } else {
      _pauseStartedAt = now;
    }
    setState(() => _paused = !_paused);
    _lastTickAt = now;
  }

  void _onArenaTapDown(
    TapDownDetails details,
    double side,
    double diameter,
  ) {
    if (!_running || _paused || _finished) return;
    // localPosition 已是靶场内部坐标（GestureDetector 就是靶场本身），
    // 不能再扣居中偏移，否则宽屏上点击位置被整体左上偏移。
    final Offset tap = details.localPosition;
    final Offset targetPx = handEyeTargetPixel(_target, side);

    final bool hit = handEyeIsHit(
      tap: tap,
      targetCenter: targetPx,
      targetDiameter: diameter,
    );
    if (hit) {
      HapticFeedback.lightImpact();
      unawaited(SoundService.play(SoundKind.hit));
      _hits++;
      _consecutiveEmpty = 0;
      _hitReactionMs.add(_targetElapsedMs);
      _nextTarget();
    } else {
      // 点空白或点到干扰靶：记误点，连点达阈值判无效。
      unawaited(SoundService.play(SoundKind.miss));
      _falseAlarms++;
      _consecutiveEmpty++;
      if (handEyeIsInvalid(consecutiveEmptyTaps: _consecutiveEmpty)) {
        _invalid = true;
      }
      setState(() {});
    }
  }

  void _nextTarget() {
    _targetIndex++;
    if (_targetIndex >= handEyeTotalTargets) {
      _finish();
    } else {
      _spawnTarget();
    }
  }

  Future<void> _finish() async {
    _ticker?.cancel();
    _running = false;
    _paused = false;
    _finished = true;
    setState(() {});

    final double accuracy = handEyeAccuracy(
      hits: _hits,
      misses: _misses,
    );
    final double score = handEyeEffectiveScore(
      hits: _hits,
      accuracy: accuracy,
    );
    final int avgReaction = _hitReactionMs.isEmpty
        ? 0
        : (_hitReactionMs.reduce((int a, int b) => a + b) /
            _hitReactionMs.length).round();
    final int durationSec = _runStartedAt == null
        ? 0
        : handEyeDurationSec(
            startedAt: _runStartedAt!,
            now: DateTime.now(),
            pausedAccumMs: _pausedAccumMs,
            pauseStartedAt: _pauseStartedAt,
          );
    // 自适应：命中率 ≥80% 为好，<60% 为差，中间中性。
    final bool? good = accuracy >= 80 ? true : (accuracy < 60 ? false : null);
    final AdaptiveOutcome outcome = await AdaptiveService.record(
      'hand_eye',
      good: good,
      minLevel: minLevel,
      maxLevel: maxLevel,
    );

    if (!mounted) return;
    await submitTrainingResult(
      context,
      exerciseId: 'hand_eye',
      score: score,
      accuracy: accuracy,
      countBest: !_invalid,
      durationSec: durationSec,
      title: '追光命中完成',
      scoreText: findExercise('hand_eye')!.formatScore(score),
      details: <String>[
        '命中 $_hits / 漏 $_misses / 误 $_falseAlarms',
        '平均命中反应时 $avgReaction ms · ${handEyeLevelLabels[_level - 1]}档',
        if (_invalid) '连续误点 ${_consecutiveEmpty} 次 · 本轮不计入最佳',
        outcome.hint,
      ],
      onRetry: _start,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Exercise exercise = findExercise('hand_eye')!;
    final double hPad = Responsive.horizontalPadding(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(exercise.title),
        actions: <Widget>[
          ValueListenableBuilder<bool>(
            valueListenable: SoundService.enabledNotifier,
            builder: (BuildContext context, bool enabled, Widget? child) {
              return IconButton(
                tooltip: enabled ? '关闭音效' : '开启音效',
                icon: Icon(
                  enabled
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                ),
                onPressed: () =>
                    unawaited(SoundService.setEnabled(!enabled)),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 14),
          child: Responsive.wrap(
            context,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TrainingIntro(
                  icon: Icons.track_changes_rounded,
                  color: AppTheme.handEye,
                  title: '规则：点到靶标当前位置',
                  description:
                      '点中靶才算命中；点空白记误点，超时记漏击。'
                      '一轮 ${handEyeTotalTargets} 靶，连误 3 次不计最佳。',
                ),
                const SizedBox(height: 6),
                const SafetyNotice(
                  message: '靶标移动较快，出现眩晕、恶心请立即停止。',
                ),
                const SizedBox(height: 8),
                LevelSelector(
                  labels: handEyeLevelLabels,
                  selected: _level - 1,
                  color: AppTheme.handEye,
                  onChanged: (int i) {
                    if (_running) return;
                    final int level = i + 1;
                    setState(() => _level = level);
                    AdaptiveService.setLevel('hand_eye', level);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      '第 ${min(_targetIndex + 1, handEyeTotalTargets)} / $handEyeTotalTargets 靶',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      '命中 $_hits · 漏 $_misses · 误 $_falseAlarms',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _targetIndex / handEyeTotalTargets,
                    minHeight: 8,
                    backgroundColor: AppTheme.divider,
                    color: AppTheme.handEye,
                  ),
                ),
                const SizedBox(height: 10),
                if (_invalid)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.tint(AppTheme.wrong),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '连续误点 ${_consecutiveEmpty} 次，本轮成绩不计入最佳，稳住再点',
                      style: TextStyle(fontSize: 12, color: AppTheme.wrong),
                    ),
                  ),
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final double baseSide = handEyeArenaSide(Size(
                      constraints.maxWidth,
                      constraints.maxHeight.isFinite
                          ? constraints.maxHeight
                          : constraints.maxWidth,
                    ));
                    final double side = handEyeFitArenaSide(
                      baseSide,
                      MediaQuery.sizeOf(context).height,
                    );
                    final double scale = side / 350.0;
                    final double diameter = handEyeTargetSize(_config, scale);
                    return Center(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (TapDownDetails d) =>
                            _onArenaTapDown(d, side, diameter),
                        child: Container(
                          width: side,
                          height: side,
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radius),
                            border: Border.all(color: AppTheme.divider),
                          ),
                          child: _running
                              ? Stack(
                                  children: <Widget>[
                                    ..._decoys.map<Widget>(
                                      (Offset o) => _buildDot(
                                        o,
                                        diameter,
                                        AppTheme.handEye,
                                        side,
                                        decoy: true,
                                      ),
                                    ),
                                    _buildDot(
                                      _target,
                                      diameter,
                                      AppTheme.handEye,
                                      side,
                                    ),
                                  ],
                                )
                              : Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: <Widget>[
                                      Icon(
                                        Icons.track_changes_rounded,
                                        size: 54,
                                        color: AppTheme.handEye,
                                      ),
                                      const SizedBox(height: 14),
                                      Text(
                                        _finished ? '训练完成' : '点击开始，追住靶标',
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                if (!_running)
                  ActionButton(
                    label: '开始 ${handEyeTotalTargets} 靶挑战',
                    icon: Icons.play_arrow_rounded,
                    color: AppTheme.handEye,
                    onPressed: _start,
                  )
                else
                  TrainingControls(
                    paused: _paused,
                    color: AppTheme.handEye,
                    onTogglePause: _togglePause,
                    onStop: _finish,
                    stopLabel: '结束并查看成绩',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDot(
    Offset normalized,
    double diameter,
    Color color,
    double side, {
    bool decoy = false,
  }) {
    // 与命中判定共用同一坐标换算：靶心恒在 normalized * side。
    final Offset center = handEyeTargetPixel(normalized, side);
    return Positioned(
      left: center.dx - diameter / 2,
      top: center.dy - diameter / 2,
      child: Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          // 诱饵与目标同色，只靠是否带准星区分身份，构成真正的同类干扰。
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: color, width: decoy ? 2 : 3),
        ),
        child: decoy
            ? Container(
                width: diameter * 0.28,
                height: diameter * 0.28,
                decoration: const BoxDecoration(
                    color: Colors.white, shape: BoxShape.circle),
              )
            : Icon(Icons.center_focus_strong_rounded,
                color: Colors.white, size: diameter * 0.5),
      ),
    );
  }
}
