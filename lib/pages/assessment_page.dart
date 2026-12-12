import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../data/exercises.dart';
import '../services/level_service.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';

/// 初始测评（M-09）：3 分钟小测，三段——反应时 / 数字广度 / 舒尔特 3×3。
/// 综合得分映射到速读级别 L1–L6；可跳过，跳过则用默认 L1。
class AssessmentPage extends StatefulWidget {
  AssessmentPage({super.key});

  @override
  State<AssessmentPage> createState() => _AssessmentPageState();
}

enum _Phase { intro, reaction, span, schulte, result }

class _AssessmentPageState extends State<AssessmentPage> {
  final Random _random = Random();
  Timer? _timer;

  _Phase _phase = _Phase.intro;
  int _step = 0;

  // 反应时：3 次，随机等待后亮灯点击
  final List<int> _reactionMs = <int>[];
  DateTime? _lightOn;
  bool _waiting = false;
  bool _lit = false;

  // 数字广度：顺背，长度 3→7
  late List<int> _digits;
  final List<int> _spanPassed = <int>[];

  // 舒尔特 3×3
  late List<int> _cells;
  int _next = 1;
  Stopwatch? _stopwatch;
  int _schulteMs = 0;

  @override
  void initState() {
    super.initState();
    _prepareSpan();
    _cells = List<int>.generate(9, (int i) => i + 1)..shuffle(_random);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stopwatch?.stop();
    super.dispose();
  }

  // —— 阶段一：反应时 ——
  void _beginReaction() {
    setState(() {
      _phase = _Phase.reaction;
      _step = 0;
      _reactionMs.clear();
      _waiting = true;
      _lit = false;
    });
    _scheduleLight();
  }

  void _scheduleLight() {
    _timer?.cancel();
    _timer = Timer(
      Duration(milliseconds: 800 + _random.nextInt(1600)),
      () {
        if (!mounted || _phase != _Phase.reaction) return;
        setState(() {
          _waiting = false;
          _lit = true;
          _lightOn = DateTime.now();
        });
      },
    );
  }

  void _onLightTap() {
    if (_phase != _Phase.reaction) return;
    if (_waiting) {
      // 抢跑：重来这一次
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('还没亮就点了，这一次重来'),
          duration: Duration(milliseconds: 700),
        ),
      );
      _scheduleLight();
      return;
    }
    if (!_lit) return;
    final int ms = DateTime.now().difference(_lightOn!).inMilliseconds;
    _timer?.cancel();
    setState(() {
      _reactionMs.add(ms);
      _lit = false;
      _waiting = false;
    });
    if (_reactionMs.length >= 3) {
      _timer = Timer(const Duration(milliseconds: 500), _beginSpan);
    } else {
      _timer = Timer(const Duration(milliseconds: 600), _scheduleLight);
    }
  }

  // —— 阶段二：数字广度 ——
  void _prepareSpan() {
    final int len = 3 + _spanPassed.length;
    _digits = List<int>.generate(len, (_) => _random.nextInt(10));
  }

  void _beginSpan() {
    setState(() {
      _phase = _Phase.span;
      _spanPassed.clear();
    });
    _showDigits();
  }

  void _showDigits() {
    _prepareSpan();
    setState(() {
      _phase = _Phase.span;
      _step = _digits.length;
    });
    // 每位 600ms 展示，展示完清空让用户作答。
    _timer = Timer(Duration(milliseconds: _digits.length * 600), () {
      if (!mounted || _phase != _Phase.span) return;
      setState(() => _step = 0);
    });
  }

  void _onSpanAnswer(String input) {
    if (_phase != _Phase.span || _step != 0) return;
    final String expected = _digits.join();
    if (input.trim() == expected) {
      setState(() => _spanPassed.add(_digits.length));
      if (_digits.length >= 7) {
        _timer = Timer(const Duration(milliseconds: 400), _beginSchulte);
      } else {
        _timer = Timer(const Duration(milliseconds: 400), _showDigits);
      }
    } else {
      // 答错：本阶段结束，记录已达成的广度。
      _timer = Timer(const Duration(milliseconds: 400), _beginSchulte);
    }
  }

  // —— 阶段三：舒尔特 3×3 ——
  void _beginSchulte() {
    setState(() {
      _phase = _Phase.schulte;
      _cells = List<int>.generate(9, (int i) => i + 1)..shuffle(_random);
      _next = 1;
    });
    _stopwatch = Stopwatch()..start();
  }

  void _onCellTap(int value) {
    if (_phase != _Phase.schulte || value != _next) return;
    setState(() => _next++);
    if (_next > 9) {
      _stopwatch?.stop();
      _schulteMs = _stopwatch?.elapsedMilliseconds ?? 0;
      _timer = Timer(const Duration(milliseconds: 400), _showResult);
    }
  }

  // —— 结果：综合评分 → 级别 ——
  int get _avgReaction {
    if (_reactionMs.isEmpty) return 9999;
    return (_reactionMs.reduce((int a, int b) => a + b) / _reactionMs.length)
        .round();
  }

  int get _recommendedLevel {
    int score = 0;
    // 反应时：≤220ms 满分，≥600ms 0 分
    score += ((600 - _avgReaction) / 63).clamp(0, 6).round();
    // 数字广度：3→0 分，7→6 分
    score += ((_spanPassed.isEmpty ? 3 : _spanPassed.last) - 3).clamp(0, 6);
    // 舒尔特 3×3：≤15s 满分，≥60s 0 分
    final double sec = _schulteMs / 1000.0;
    score += ((60 - sec) / 7.5).clamp(0, 6).round();
    return (score / 3).round().clamp(1, 6);
  }

  Future<void> _showResult() async {
    setState(() => _phase = _Phase.result);
    await SpeedLevelService.setLevel(_recommendedLevel);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('初始测评')),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            Responsive.horizontalPadding(context),
            12,
            Responsive.horizontalPadding(context),
            28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildProgress(),
              SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  child: _buildPhase(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgress() {
    final int current = switch (_phase) {
      _Phase.intro => 0,
      _Phase.reaction => 1,
      _Phase.span => 2,
      _Phase.schulte => 3,
      _Phase.result => 4,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: current / 4,
            minHeight: 8,
            color: AppTheme.primary,
            backgroundColor: AppTheme.divider,
          ),
        ),
        SizedBox(height: 6),
        Text(
          '约 3 分钟 · 可随时退出，退出则用默认级别',
          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  Widget _buildPhase() {
    switch (_phase) {
      case _Phase.intro:
        return _buildIntro();
      case _Phase.reaction:
        return _buildReaction();
      case _Phase.span:
        return _buildSpan();
      case _Phase.schulte:
        return _buildSchulte();
      case _Phase.result:
        return _buildResult();
    }
  }

  Widget _buildIntro() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.assessment_rounded,
                  size: 40, color: AppTheme.primary),
              SizedBox(height: 12),
              Text(
                '找到你的起点',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '三段小测：反应速度、数字记忆广度、舒尔特方格。系统会据此推荐速读级别，之后每 3 次水平测试达标仍会自动升级。',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.6,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _beginReaction,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('开始测评'),
        ),
        SizedBox(height: 10),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('跳过，用默认级别'),
        ),
      ],
    );
  }

  Widget _buildReaction() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          '① 反应速度 · ${_reactionMs.length + 1} / 3',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
        SizedBox(height: 6),
        Text(
          '圆点变亮时立刻点击，共 3 次；提前点会重来。',
          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
        SizedBox(height: 24),
        GestureDetector(
          onTap: _onLightTap,
          child: Container(
            height: 240,
            decoration: BoxDecoration(
              color: _lit ? AppTheme.reaction : AppTheme.surface,
              borderRadius: BorderRadius.circular(24),
            ),
            alignment: Alignment.center,
            child: Text(
              _lit ? '点！' : (_waiting ? '等待亮灯…' : '准备'),
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: _lit ? Colors.white : AppTheme.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSpan() {
    final bool showing = _step > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          '② 数字广度 · 当前 ${_digits.length} 位',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
        SizedBox(height: 6),
        Text(
          '记住闪过的数字，按顺序输入。答对自动加长，答错进入下一项。',
          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
        SizedBox(height: 24),
        Container(
          height: 160,
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          alignment: Alignment.center,
          child: showing
              ? Text(
                  _digits.join(' '),
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 6,
                    color: AppTheme.textPrimary,
                  ),
                )
              : TextField(
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: '输入刚才的数字',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onSubmitted: _onSpanAnswer,
                ),
        ),
      ],
    );
  }

  Widget _buildSchulte() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          '③ 舒尔特方格 · 下一个 $_next',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
        SizedBox(height: 6),
        Text(
          '眼睛尽量不动，从 1 依次点到 9。',
          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
        SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: _cells.map<Widget>((int number) {
            final bool done = number < _next;
            return Material(
              color: done ? AppTheme.tint(AppTheme.schulte) : AppTheme.surface,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () => _onCellTap(number),
                borderRadius: BorderRadius.circular(14),
                child: Center(
                  child: Text(
                    '$number',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: done ? AppTheme.schulte : AppTheme.textPrimary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildResult() {
    final int level = _recommendedLevel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: <Widget>[
              Icon(Icons.emoji_events_rounded,
                  size: 52, color: AppTheme.primary),
              SizedBox(height: 12),
              Text(
                '推荐起始级别 L$level',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 6),
              Text(
                '目标速度 ${SpeedLevelService.cpmOf(level)} 字/分',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 18),
              _buildMetric('平均反应时', '${_avgReaction} ms'),
              _buildMetric(
                '数字广度',
                '${_spanPassed.isEmpty ? 3 : _spanPassed.last} 位',
              ),
              _buildMetric(
                '舒尔特 3×3',
                '${(_schulteMs / 1000).toStringAsFixed(1)} s',
              ),
            ],
          ),
        ),
        SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(
            AppRoutes.home,
            (Route<dynamic> route) => false,
          ),
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.check_rounded),
          label: const Text('用这个级别开始'),
        ),
      ],
    );
  }

  Widget _buildMetric(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(label, style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
