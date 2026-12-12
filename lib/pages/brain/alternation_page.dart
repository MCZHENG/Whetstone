import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 双手交替挑战：同手轮（左手 F D S A F D S A）vs 交替轮（F J D K S L A ;）。
/// 两轮都是 8 键，交替轮多出来的时间就是「双侧切换代价」。
class AlternationPage extends StatefulWidget {
  AlternationPage({super.key});

  @override
  State<AlternationPage> createState() => _AlternationPageState();
}

List<String> _leftKeys = <String>['F', 'D', 'S', 'A'];
List<String> _rightKeys = <String>['J', 'K', 'L', ';'];

class _AlternationPageState extends State<AlternationPage> {
  // 0=未开始 1=同手轮 2=交替轮 3=完成
  int _stage = 0;
  List<String> _sequence = <String>[];
  int _pos = 0;
  Stopwatch _stopwatch = Stopwatch();

  int _sameHandMs = 0;
  int _alternateMs = 0;

  @override
  void dispose() {
    super.dispose();
  }

  void _startComparison() {
    setState(() {
      _stage = 1;
      _sequence = <String>['F', 'D', 'S', 'A', 'F', 'D', 'S', 'A'];
      _pos = 0;
    });
  }

  void _tap(String key) {
    if (_stage != 1 && _stage != 2) return;
    if (key != _sequence[_pos]) return; // 按错忽略，等按对的

    if (_pos == 0) {
      _stopwatch = Stopwatch()..start();
    }
    setState(() => _pos++);

    if (_pos >= _sequence.length) {
      _stopwatch.stop();
      if (_stage == 1) {
        _sameHandMs = _stopwatch.elapsedMilliseconds;
        setState(() {
          _stage = 2;
          _sequence = <String>['F', 'J', 'D', 'K', 'S', 'L', 'A', ';'];
          _pos = 0;
        });
      } else {
        _alternateMs = _stopwatch.elapsedMilliseconds;
        setState(() => _stage = 3);
        _finish();
      }
    }
  }

  Future<void> _finish() async {
    final double samePerKey = _sameHandMs / 8;
    final double altPerKey = _alternateMs / 8;
    final int cost = (altPerKey - samePerKey).round();
    // 两轮各自的 Stopwatch 用时之和即本次训练时长。
    final int durationSec = ((_sameHandMs + _alternateMs) / 1000).round();

    await submitTrainingResult(
      context,
      exerciseId: 'alternation',
      score: cost.toDouble(),
      durationSec: durationSec,
      title: '双手交替完成',
      scoreText: '切换代价 $cost ms',
      details: <String>[
        '同手轮 ${samePerKey.round()} ms / 键',
        '交替轮 ${altPerKey.round()} ms / 键',
        '切换代价 = 交替轮每键 − 同手轮每键，反映双侧整合效率',
      ],
      onRetry: () {
        _reset();
        _startComparison();
      },
    );
  }

  void _reset() {
    setState(() {
      _stage = 0;
      _pos = 0;
    });
  }

  String get _stageLabel {
    switch (_stage) {
      case 0:
        return '点「开始对比」后先做同手轮';
      case 1:
        return '同手轮：只用左手，按亮起的键';
      case 2:
        return '交替轮：左右手严格交替';
      default:
        return '完成！同手 ${(_sameHandMs / 8).round()} ms · 交替 ${(_alternateMs / 8).round()} ms';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('双手交替挑战')),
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
                icon: Icons.swipe_rounded,
                color: AppTheme.alternation,
                title: '两轮对比，测出切换代价',
                description:
                    '同手轮全用左手（F D S A F D S A），交替轮左右手严格交替（F J D K S L A ;）。两轮都是 8 键，多出来的时间就是「双侧切换代价」。',
              ),
              SizedBox(height: 18),
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: <Widget>[
                    Text(
                      _stageLabel,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _stage == 0
                            ? AppTheme.textSecondary
                            : AppTheme.alternation,
                      ),
                    ),
                    SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        _miniStat(
                          '同手轮 · 每键 ms',
                          _sameHandMs > 0
                              ? '${(_sameHandMs / 8).round()}'
                              : '—',
                        ),
                        SizedBox(width: 12),
                        _miniStat(
                          '交替轮 · 每键 ms',
                          _alternateMs > 0
                              ? '${(_alternateMs / 8).round()}'
                              : '—',
                        ),
                        SizedBox(width: 12),
                        _miniStat(
                          '切换代价 ms',
                          _alternateMs > 0
                              ? '${(_alternateMs / 8 - _sameHandMs / 8).round()}'
                              : '—',
                          highlight: _alternateMs > 0,
                        ),
                      ],
                    ),
                    SizedBox(height: 14),
                    Text(
                      _stage == 0
                          ? '按亮起的键，越快越好'
                          : _stage == 3
                              ? '再来一轮可以降低波动'
                              : '第 ${_pos + 1} / 8 键',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),
              _keyboard(),
              SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: (_stage == 1 || _stage == 2)
                          ? null
                          : _reset,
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
                      onPressed: (_stage == 0 || _stage == 3)
                          ? _startComparison
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.alternation,
                        foregroundColor: Colors.white,
                        minimumSize: Size(0, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: Icon(Icons.play_arrow_rounded),
                      label: Text('开始对比'),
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

  Widget _miniStat(String label, String value, {bool highlight = false}) {
    return Column(
      children: <Widget>[
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: highlight ? AppTheme.alternation : AppTheme.textPrimary,
          ),
        ),
        SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _keyboard() {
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
              _leftKeys.length,
              (int i) => Expanded(child: _keyButton(_leftKeys[i])),
            ),
          ),
          SizedBox(height: 8),
          Row(
            children: List<Widget>.generate(
              _rightKeys.length,
              (int i) => Expanded(child: _keyButton(_rightKeys[i])),
            ),
          ),
          SizedBox(height: 6),
          Text(
            '上行左手 F D S A · 下行右手 J K L ;',
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _keyButton(String label) {
    final bool active =
        (_stage == 1 || _stage == 2) &&
            _pos < _sequence.length &&
            _sequence[_pos] == label;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: active ? AppTheme.alternation : AppTheme.divider,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: (_stage == 1 || _stage == 2) ? () => _tap(label) : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 62,
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: active ? Colors.white : AppTheme.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
