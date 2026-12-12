import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 手指序列挑战：按屏幕给的指序依次按键，错键标红并继续。
/// 一轮 5 题，统计准确率与平均用时。
class FingerSeqPage extends StatefulWidget {
  FingerSeqPage({super.key});

  @override
  State<FingerSeqPage> createState() => _FingerSeqPageState();
}

class _KeyDef {
  _KeyDef(this.label, this.finger);
  final String label;
  final String finger;
}

// 左手：A=小指 S=无名 D=中指 F=食指；右手：J=食指 K=中指 L=无名 ;=小指
List<_KeyDef> _leftKeys = <_KeyDef>[
  _KeyDef('A', '小指'),
  _KeyDef('S', '无名'),
  _KeyDef('D', '中指'),
  _KeyDef('F', '食指'),
];

List<_KeyDef> _rightKeys = <_KeyDef>[
  _KeyDef('J', '食指'),
  _KeyDef('K', '中指'),
  _KeyDef('L', '无名'),
  _KeyDef(';', '小指'),
];

class _FingerSeqPageState extends State<FingerSeqPage> {
  static int seqLength = 8;
  static int sequences = 5;
  final Random _random = Random();

  bool _mixed = false;
  bool _running = false;
  int _seqIndex = 0;
  List<String> _sequence = <String>[];
  int _pos = 0;
  int _hits = 0;
  int _errors = 0;
  final List<int> _seqTimes = <int>[];
  String? _wrongKey; // 短暂标红的键
  Timer? _wrongTimer;
  Stopwatch _stopwatch = Stopwatch();

  List<_KeyDef> get _keys =>
      _mixed ? <_KeyDef>[..._leftKeys, ..._rightKeys] : _leftKeys;

  @override
  void dispose() {
    _wrongTimer?.cancel();
    super.dispose();
  }

  void _setMode(bool mixed) {
    if (_running) return;
    setState(() {
      _mixed = mixed;
      _running = false;
      _seqIndex = 0;
      _hits = 0;
      _errors = 0;
    });
  }

  void _start() {
    setState(() {
      _running = true;
      _seqIndex = 0;
      _hits = 0;
      _errors = 0;
      _seqTimes.clear();
    });
    _newSequence();
  }

  void _newSequence() {
    final List<_KeyDef> pool = _keys;
    final List<String> labels =
        pool.map((_KeyDef k) => k.label).toList();
    setState(() {
      _sequence = List<String>.generate(
        seqLength,
        (_) => labels[_random.nextInt(labels.length)],
      );
      _pos = 0;
    });
    _stopwatch = Stopwatch()..start();
  }

  void _tap(String label) {
    if (!_running) return;
    if (label == _sequence[_pos]) {
      _hits++;
      setState(() => _pos++);
      if (_pos >= seqLength) {
        _stopwatch.stop();
        _seqTimes.add(_stopwatch.elapsedMilliseconds);
        if (_seqIndex >= sequences - 1) {
          _finish();
        } else {
          setState(() => _seqIndex++);
          _newSequence();
        }
      }
    } else {
      _errors++;
      setState(() => _wrongKey = label);
      _wrongTimer?.cancel();
      _wrongTimer = Timer(Duration(milliseconds: 350), () {
        if (mounted) setState(() => _wrongKey = null);
      });
    }
  }

  Future<void> _finish() async {
    setState(() => _running = false);
    final int total = _hits + _errors;
    final double accuracy = total == 0 ? 0 : _hits * 100 / total;
    final double avg = _seqTimes.isEmpty
        ? 0
        : _seqTimes.reduce((int a, int b) => a + b) /
            _seqTimes.length;
    // 每串用时已记录，累加为本次训练总时长。
    final int measuredMs = _seqTimes.fold<int>(0, (int a, int b) => a + b);
    final int durationSec = measuredMs > 0
        ? (measuredMs / 1000).round()
        : sequences * 6;

    await submitTrainingResult(
      context,
      exerciseId: 'finger_seq',
      score: accuracy,
      durationSec: durationSec,
      title: '手指序列完成',
      scoreText: '准确率 ${accuracy.round()}%',
      details: <String>[
        '5 串 × 8 键，错误 $_errors 次',
        '平均每串 ${avg.round()} ms',
        '小指与无名指的表征最难分开，错得多很正常',
      ],
      onRetry: _start,
    );
  }

  void _reset() {
    setState(() {
      _running = false;
      _seqIndex = 0;
      _hits = 0;
      _errors = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('手指序列挑战')),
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
                icon: Icons.pan_tool_rounded,
                color: AppTheme.fingerSeq,
                title: '小指、无名指最「糊」，专门练它',
                description:
                    '按屏幕给的指序依次按键，按错标红并继续。一轮 5 串 × 8 键，练的是运动皮层里手指表征的分化。',
              ),
              SizedBox(height: 14),
              LevelSelector(
                labels: <String>['左手单手', '双手混合'],
                selected: _mixed ? 1 : 0,
                color: AppTheme.fingerSeq,
                onChanged: (int i) => _setMode(i == 1),
              ),
              SizedBox(height: 16),
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: <Widget>[
                    Text(
                      _running
                          ? '第 ${_seqIndex + 1} / $sequences 串 · 第 ${_pos + 1} / $seqLength 键'
                          : '点「开始」出第一串指序',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    SizedBox(height: 10),
                    if (_running)
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children:
                            List<Widget>.generate(seqLength, (int i) {
                          final bool done = i < _pos;
                          final bool current = i == _pos;
                          return Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: done
                                  ? AppTheme.tint(AppTheme.fingerSeq)
                                  : current
                                      ? AppTheme.fingerSeq
                                      : AppTheme.divider,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _sequence[i],
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: current
                                    ? Colors.white
                                    : done
                                        ? AppTheme.fingerSeq
                                        : AppTheme.textSecondary,
                              ),
                            ),
                          );
                        }),
                      )
                    else
                      SizedBox(height: 34),
                  ],
                ),
              ),
              SizedBox(height: 16),
              _keyboard(),
              SizedBox(height: 6),
              Text(
                '命中 $_hits · 错误 $_errors',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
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
                        backgroundColor: AppTheme.fingerSeq,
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

  Widget _keyboard() {
    final List<_KeyDef> keys = _keys;
    return Container(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: List<Widget>.generate(
              keys.length,
              (int i) => Expanded(child: _keyButton(keys[i])),
            ),
          ),
        ],
      ),
    );
  }

  Widget _keyButton(_KeyDef key) {
    final bool isNext =
        _running && _sequence.isNotEmpty && _sequence[_pos] == key.label;
    final bool isWrong = _wrongKey == key.label;
    Color bg = AppTheme.divider;
    Color fg = AppTheme.textPrimary;
    if (isNext) {
      bg = AppTheme.fingerSeq;
      fg = Colors.white;
    } else if (isWrong) {
      bg = Colors.red;
      fg = Colors.white;
    }
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: _running ? () => _tap(key.label) : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 64,
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  key.label,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: fg,
                  ),
                ),
                Text(
                  key.finger,
                  style: TextStyle(
                    fontSize: 13,
                    color: fg == Colors.white
                        ? Color(0xCCFFFFFF)
                        : AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
