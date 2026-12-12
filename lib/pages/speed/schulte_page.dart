import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../services/adaptive_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

class SchultePage extends StatefulWidget {
  SchultePage({super.key});

  @override
  State<SchultePage> createState() => _SchultePageState();
}

class _SchultePageState extends State<SchultePage> {
  static const int _minSize = 3;
  static const int _maxSize = 6;
  int _size = 3;
  String _adaptiveHint = '连续 3 次零失误升档 · 连续 2 次失误≥2 降档';
  late List<int> _numbers;
  int _next = 1;
  int _mistakes = 0;

  Stopwatch? _stopwatch;
  Timer? _ticker;
  Duration _elapsed = Duration.zero;
  bool _running = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _loadAdaptive();
  }

  Future<void> _loadAdaptive() async {
    final int level = await AdaptiveService.loadLevel(
      'schulte',
      minLevel: _minSize,
      maxLevel: _maxSize,
    );
    if (!mounted) return;
    setState(() {
      _size = level;
      _numbers = List<int>.generate(_size * _size, (int i) => i + 1)..shuffle();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _reset({int? size}) {
    _ticker?.cancel();
    setState(() {
      if (size != null) _size = size;
      _numbers = List<int>.generate(_size * _size, (int i) => i + 1)..shuffle();
      _next = 1;
      _mistakes = 0;
      _elapsed = Duration.zero;
      _running = false;
      _finished = false;
    });
  }

  void _start() {
    _stopwatch = Stopwatch()..start();
    _running = true;
    _ticker = Timer.periodic(Duration(milliseconds: 50), (Timer timer) {
      if (!mounted) return;
      setState(() => _elapsed = _stopwatch!.elapsed);
    });
  }

  void _onNumberTap(int value) {
    if (_finished) return;
    if (!_running) _start();

    if (value == _next) {
      setState(() => _next++);
      if (_next > _size * _size) {
        _complete();
      }
    } else {
      setState(() => _mistakes++);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('点错了，下一个应该是 $_next'),
          duration: Duration(milliseconds: 700),
        ),
      );
    }
  }

  Future<void> _complete() async {
    _stopwatch?.stop();
    _ticker?.cancel();
    final Duration elapsed = _stopwatch?.elapsed ?? Duration.zero;
    final double seconds = elapsed.inMilliseconds / 1000.0;

    setState(() {
      _finished = true;
      _elapsed = elapsed;
    });

    // 准确率 = 正确点击 / 全部点击；自适应：零失误升档、失误≥2 降档。
    final int totalTaps = _size * _size + _mistakes;
    final double accuracy = totalTaps == 0
        ? 100
        : (_size * _size) / totalTaps * 100;
    final AdaptiveOutcome outcome = await AdaptiveService.record(
      'schulte',
      good: _mistakes == 0 ? true : (_mistakes >= 2 ? false : null),
      minLevel: _minSize,
      maxLevel: _maxSize,
    );
    if (!mounted) return;
    setState(() {
      if (outcome.promoted || outcome.demoted) _size = outcome.level;
      _adaptiveHint = outcome.hint;
    });

    await submitTrainingResult(
      context,
      exerciseId: 'schulte',
      score: seconds,
      accuracy: accuracy,
      durationSec: elapsed.inSeconds,
      title: '完成 ${_size}×${_size} 方格',
      scoreText: findExercise('schulte')!.formatScore(seconds),
      details: <String>[
        '点错 $_mistakes 次 · 共 ${_size * _size} 格',
        outcome.promoted
            ? '自适应：已升到 ${_size}×${_size}'
            : outcome.demoted
                ? '自适应：已降到 ${_size}×${_size}'
                : outcome.hint,
      ],
      onRetry: () => _reset(size: _size),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('舒尔特方格')),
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
                icon: Icons.grid_view_rounded,
                color: AppTheme.schulte,
                title: '目标：视幅扩大 + 扫视更快',
                description:
                    '眼睛尽量固定在中心，用余光找数字，从 1 依次点完。5×5 参考：优秀 <30s，达标 <70s。',
              ),
              SizedBox(height: 18),
              _buildSizeSelector(),
              SizedBox(height: 6),
              Text(
                _adaptiveHint,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  _buildStat('用时', '${(_elapsed.inMilliseconds / 1000).toStringAsFixed(1)} s'),
                  _buildStat('下一个', '$_next'),
                  _buildStat('点错', '$_mistakes 次'),
                ],
              ),
              SizedBox(height: 14),
              GridView.count(
                crossAxisCount: _size,
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: _numbers.map<Widget>(_buildCell).toList(),
              ),
              SizedBox(height: 18),
              ActionButton(
                label: '重新打乱',
                icon: Icons.shuffle_rounded,
                color: AppTheme.schulte,
                onPressed: () => _reset(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSizeSelector() {
    return Container(
      padding: EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Color(0xFFEDEFF6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: List<int>.generate(
          _maxSize - _minSize + 1,
          (int i) => _minSize + i,
        ).map<Widget>(_buildSizeButton).toList(),
      ),
    );
  }

  Widget _buildSizeButton(int size) {
    final bool selected = _size == size;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (_running) return;
          AdaptiveService.setLevel('schulte', size);
          _reset(size: size);
        },
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppTheme.schulte : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Center(
            child: Text(
              '$size×$size',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppTheme.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      children: <Widget>[
        Text(label, style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
        SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildCell(int number) {
    final bool done = number < _next;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onNumberTap(number),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            color: done ? AppTheme.tint(AppTheme.schulte) : AppTheme.surface,
            border: Border.all(
              color: done ? AppTheme.schulte : AppTheme.divider,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: Text(
              '$number',
              style: TextStyle(
                fontSize: _size >= 5 ? (_size == 6 ? 18 : 21) : 26,
                fontWeight: FontWeight.w800,
                color: done ? AppTheme.schulte : AppTheme.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
