import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

class ReactionPage extends StatefulWidget {
  ReactionPage({super.key});

  @override
  State<ReactionPage> createState() => _ReactionPageState();
}

enum _Phase { ready, waiting, go, falseStart, finished }

class _ReactionPageState extends State<ReactionPage> {
  static int totalRounds = 5;

  final Random _random = Random();
  final List<int> _records = <int>[];
  int _falseStarts = 0; // M-16：抢跑次数，占比 >30% 不计最佳

  Timer? _timer;
  Stopwatch? _stopwatch;
  _Phase _phase = _Phase.ready;
  int _lastMs = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startRound() {
    _timer?.cancel();
    setState(() => _phase = _Phase.waiting);

    // 随机等待，避免用户靠节奏预判。
    final Duration delay = Duration(milliseconds: 1000 + _random.nextInt(2500));
    _timer = Timer(delay, () {
      if (!mounted) return;
      _stopwatch = Stopwatch()..start();
      setState(() => _phase = _Phase.go);
    });
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    switch (_phase) {
      case _Phase.ready:
        _startRound();
        break;
      case _Phase.waiting:
        _timer?.cancel();
        setState(() {
          _falseStarts++;
          _phase = _Phase.falseStart;
        });
        break;
      case _Phase.falseStart:
        _startRound();
        break;
      case _Phase.go:
        _stopwatch?.stop();
        final int ms = _stopwatch?.elapsedMilliseconds ?? 0;
        _records.add(ms);
        setState(() {
          _lastMs = ms;
          _phase = _Phase.ready;
        });
        if (_records.length >= totalRounds) {
          _finish();
        }
        break;
      case _Phase.finished:
        break;
    }
  }

  Future<void> _finish() async {
    setState(() => _phase = _Phase.finished);

    final int sum = _records.fold<int>(0, (int acc, int ms) => acc + ms);
    final double average = sum / _records.length;
    final int fastest = _records.reduce((int a, int b) => a < b ? a : b);
    // 每轮含约 2 秒随机等待 + 实际反应时间，按已记录的毫秒数估算总秒数。
    final int durationSec = (sum / 1000).round() + totalRounds * 2;

    // M-16：抢跑率 >30% 时成绩不计入最佳。
    final int totalAttempts = _records.length + _falseStarts;
    final double accuracy = totalAttempts == 0
        ? 100
        : _records.length / totalAttempts * 100;
    await submitTrainingResult(
      context,
      exerciseId: 'reaction',
      score: average,
      accuracy: accuracy,
      minAccuracy: 70,
      durationSec: durationSec,
      title: '平均反应时间',
      scoreText: findExercise('reaction')!.formatScore(average),
      details: <String>[
        '最快单轮：$fastest ms',
        '各轮成绩：${_records.join(' / ')} ms',
        '抢跑 $_falseStarts 次（准确率 ${accuracy.round()}%）',
      ],
      onRetry: _restart,
    );
  }

  void _restart() {
    _timer?.cancel();
    _records.clear();
    _falseStarts = 0;
    setState(() {
      _lastMs = 0;
      _phase = _Phase.ready;
    });
  }

  Color get _panelColor {
    switch (_phase) {
      case _Phase.waiting:
        return AppTheme.reaction;
      case _Phase.go:
        return AppTheme.tap;
      case _Phase.falseStart:
        return AppTheme.math;
      default:
        return Color(0xFFEDEFF6);
    }
  }

  IconData get _panelIcon {
    switch (_phase) {
      case _Phase.waiting:
        return Icons.hourglass_top_rounded;
      case _Phase.go:
        return Icons.bolt_rounded;
      case _Phase.falseStart:
        return Icons.warning_amber_rounded;
      default:
        return Icons.touch_app_rounded;
    }
  }

  String get _panelTitle {
    switch (_phase) {
      case _Phase.ready:
        return _records.isEmpty ? '点击开始' : '继续下一轮';
      case _Phase.waiting:
        return '等待信号…';
      case _Phase.go:
        return '点击！';
      case _Phase.falseStart:
        return '抢跑了！';
      case _Phase.finished:
        return '训练完成';
    }
  }

  String get _panelSubtitle {
    switch (_phase) {
      case _Phase.ready:
        return _lastMs > 0 ? '上一轮 $_lastMs ms' : '变绿后立即点击，抢跑无效';
      case _Phase.waiting:
        return '别急，等它变绿';
      case _Phase.go:
        return '越快越好';
      case _Phase.falseStart:
        return '点击这里重新开始本轮';
      case _Phase.finished:
        return '';
    }
  }

  bool get _panelTextIsWhite {
    return _phase == _Phase.waiting ||
        _phase == _Phase.go ||
        _phase == _Phase.falseStart;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(findExercise('reaction')!.title)),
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
                icon: Icons.bolt_rounded,
                color: AppTheme.reaction,
                title: '规则：看到绿色立刻点击',
                description:
                    '共 5 轮，屏幕会先变红再变绿。提前点击算抢跑，本轮需要重来。',
              ),
              SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '第 ${_records.length + 1} / $totalRounds 轮',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    '已完成 ${_records.length} 轮',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10),
              Row(
                children: List<Widget>.generate(
                  totalRounds,
                  (int index) => Expanded(
                    child: Container(
                      height: 6,
                      margin: EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: index < _records.length
                            ? AppTheme.reaction
                            : AppTheme.divider,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 20),
              GestureDetector(
                onTap: _handleTap,
                child: AnimatedContainer(
                  duration: Duration(milliseconds: 120),
                  width: double.infinity,
                  height: Responsive.scale(context, 340).clamp(340.0, 380.0),
                  decoration: BoxDecoration(
                    color: _panelColor,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        _panelIcon,
                        size: 58,
                        color: _panelTextIsWhite
                            ? Colors.white
                            : AppTheme.reaction,
                      ),
                      SizedBox(height: 16),
                      Text(
                        _panelTitle,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: _panelTextIsWhite
                              ? Colors.white
                              : AppTheme.textPrimary,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(
                        _panelSubtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: _panelTextIsWhite
                              ? Color(0xE6FFFFFF)
                              : AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16),
              Text(
                '小提示：用惯用手食指点击，成绩更稳定',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
