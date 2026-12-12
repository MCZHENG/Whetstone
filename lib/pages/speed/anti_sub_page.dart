import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/level_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 消除音读：跟随节拍用左右拇指交替敲击两块区域，
/// 同时眼睛扫过不断闪现的词语。节拍越准、坚持越久，默读越容易被抑制。
/// 节奏提示采用视觉脉冲 + 震动（零音频依赖），后续可替换为真实节奏音。
class AntiSubPage extends StatefulWidget {
  AntiSubPage({super.key});

  @override
  State<AntiSubPage> createState() => _AntiSubPageState();
}

class _AntiSubPageState extends State<AntiSubPage>
    with SingleTickerProviderStateMixin {
  static const int _sessionSeconds = 60;
  static const int _toleranceMs = 250;
  static const List<int> _bpms = <int>[70, 90, 120];
  static const List<String> _wordPool = <String>[
    '清风', '明月', '山河', '星辰', '花园', '灯火', '远山', '海浪',
    '飞鸟', '晨雾', '麦田', '城堡', '长街', '古钟', '浅滩', '稻田',
  ];

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );

  final Random _random = Random();
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _beatTimer;
  Timer? _clockTimer;

  int _bpmIndex = 1; // 默认 90 BPM
  bool _running = false;
  bool _paused = false;
  int _elapsed = 0;
  int _beatCount = 0;
  int _goodHits = 0;
  int _beatMs = 667;
  final List<int> _beatTimes = <int>[];
  String? _lastSide;
  int? _lastScoredBeat;
  String _word = '';
  String _feedback = '';

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _beatTimer?.cancel();
    _clockTimer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    // 默认 BPM 按级别分档：L1–2 慢、L3–4 中、L5–6 快
    final int level = await SpeedLevelService.load();
    _bpmIndex = ((level - 1) ~/ 2).clamp(0, _bpms.length - 1);
    if (mounted) setState(() {});
  }

  void _start() {
    _beatTimes.clear();
    _beatMs = (60000 / _bpms[_bpmIndex]).round();
    setState(() {
      _running = true;
      _paused = false;
      _elapsed = 0;
      _beatCount = 0;
      _goodHits = 0;
      _lastSide = null;
      _lastScoredBeat = null;
      _feedback = '';
    });
    _stopwatch
      ..reset()
      ..start();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (_paused || !mounted) return;
      setState(() => _elapsed++);
      if (_elapsed >= _sessionSeconds) {
        _finish();
      }
    });
    _beatTimer = Timer.periodic(
      Duration(milliseconds: _beatMs),
      (Timer t) => _onBeat(),
    );
  }

  void _onBeat() {
    if (_paused || !mounted) return;
    _beatCount++;
    _beatTimes.add(_stopwatch.elapsedMilliseconds);
    _word = _wordPool[_random.nextInt(_wordPool.length)];
    _pulse.forward(from: 0);
    HapticFeedback.mediumImpact();
    setState(() {});
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _pulse.stop();
      _stopwatch.stop();
    } else {
      _pulse.forward(from: _pulse.value);
      _stopwatch.start();
    }
  }

  void _tap(String side) {
    if (!_running || _paused) return;
    final int now = _stopwatch.elapsedMilliseconds;

    // 与最近一拍（上一拍或下一拍）的偏差
    double best = double.maxFinite;
    int? beatIdx;
    if (_beatTimes.isNotEmpty) {
      final double dPrev =
          (now - _beatTimes.last).abs().toDouble();
      if (dPrev < best) {
        best = dPrev;
        beatIdx = _beatTimes.length - 1;
      }
    }
    final int next = _beatTimes.isEmpty
        ? 0
        : _beatTimes.last + _beatMs;
    final double dNext = (next - now).abs().toDouble();
    if (dNext < best) {
      best = dNext;
      beatIdx = _beatTimes.length;
    }

    // 命中条件：偏差在容差内 + 左右交替 + 这一拍没被记过分
    final bool ok = best <= _toleranceMs &&
        beatIdx != _lastScoredBeat &&
        side != _lastSide;
    if (ok) {
      _goodHits++;
      _lastScoredBeat = beatIdx;
    }
    _lastSide = side;
    HapticFeedback.selectionClick();
    setState(() {
      _feedback = ok ? '节奏命中 $_goodHits / $_beatCount 拍' : '跟上节拍，左右交替敲';
    });
  }

  Future<void> _finish() async {
    if (!_running) return;
    _beatTimer?.cancel();
    _clockTimer?.cancel();
    _stopwatch.stop();
    setState(() {
      _running = false;
      _paused = false;
    });
    if (_beatCount < 1) return;
    final double accuracy = _goodHits / _beatCount * 100;

    await submitTrainingResult(
      context,
      exerciseId: 'anti_sub',
      score: accuracy,
      durationSec: _stopwatch.elapsed.inSeconds,
      title: '消除音读完成',
      scoreText: '${accuracy.round()} %',
      details: <String>[
        '节拍命中 $_goodHits / $_beatCount · 节奏 ${_bpms[_bpmIndex]} BPM',
        '坚持了 $_sessionSeconds 秒的左右交替敲击',
        '眼睛同时扫过闪现的词语，尽量不出声默念',
      ],
      onRetry: () async {
        await _init();
        _start();
      },
    );
  }

  String get _remainingText {
    final int remain = (_sessionSeconds - _elapsed).clamp(0, _sessionSeconds);
    final int m = remain ~/ 60;
    final int s = remain % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('消除音读')),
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
                icon: Icons.touch_app_rounded,
                color: AppTheme.antiSub,
                title: '目标：手占住节奏，嘴就念不起来',
                description:
                    '阅读时听节拍、手指敲击能抑制大脑的默读活动。跟着圆点的脉冲和震动，左右拇指交替敲击下方两块区域，同时用眼睛扫过闪现的词语，不要在心里念。',
              ),
              SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    _running ? '剩余 $_remainingText' : '节拍速度',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.antiSub,
                    ),
                  ),
                  Text(
                    _running
                        ? '命中 $_goodHits / $_beatCount'
                        : '${_bpms[_bpmIndex]} BPM · 60 秒',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              if (!_running) ...<Widget>[
                SizedBox(height: 10),
                LevelSelector(
                  labels: _bpms.map((int v) => '$v BPM').toList(),
                  selected: _bpmIndex,
                  color: AppTheme.antiSub,
                  onChanged: (int i) {
                    if (_running) return;
                    setState(() => _bpmIndex = i);
                  },
                ),
              ],
              SizedBox(height: 16),
              // 节拍圆点 + 闪现词语
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        AnimatedBuilder(
                          animation: _pulse,
                          builder: (BuildContext context, Widget? child) {
                            final double t = 1 - _pulse.value;
                            return Container(
                              width: 64 + 28 * t,
                              height: 64 + 28 * t,
                              decoration: BoxDecoration(
                                color: AppTheme.antiSub
                                    .withOpacity(0.25 + 0.75 * t),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.music_note_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                            );
                          },
                        ),
                        SizedBox(height: 22),
                        Text(
                          _running ? _word : '—',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                            letterSpacing: 4,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          _running
                              ? _feedback
                              : '跟住圆点脉冲与震动，开始后左右交替敲',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16),
              // 左右敲击区
              Row(
                children: <Widget>[
                  Expanded(child: _buildTapZone('左')),
                  SizedBox(width: 12),
                  Expanded(child: _buildTapZone('右')),
                ],
              ),
              SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _running ? _elapsed / _sessionSeconds : 0,
                  minHeight: 8,
                  backgroundColor: AppTheme.divider,
                  color: AppTheme.antiSub,
                ),
              ),
              SizedBox(height: 16),
              if (!_running)
                ActionButton(
                  label: '开始训练（60 秒）',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.antiSub,
                  onPressed: _start,
                )
              else
                TrainingControls(
                  paused: _paused,
                  color: AppTheme.antiSub,
                  onTogglePause: _togglePause,
                  onStop: _finish,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTapZone(String side) {
    return GestureDetector(
      onTapDown: (_) => _tap(side),
      child: Container(
        height: 96,
        decoration: BoxDecoration(
          color: AppTheme.tint(AppTheme.antiSub),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.antiSub, width: 1.5),
        ),
        alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.pan_tool_rounded,
                color: AppTheme.antiSub,
                size: 22,
              ),
            SizedBox(width: 8),
            Text(
              '${side}拇指敲击',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppTheme.antiSub,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
