import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 固定点凝视：盯住中心字保持眼球不动，用余光辨认周围文字，逐档扩大清晰范围。
class FixedGazePage extends StatefulWidget {
  FixedGazePage({super.key});

  @override
  State<FixedGazePage> createState() => _FixedGazePageState();
}

class _FixedGazePageState extends State<FixedGazePage> {
  // 半径档位：1cm / 1.5cm / 2cm，成绩取达到的最大清晰半径。
  static List<double> _radiusCm = <double>[1.0, 1.5, 2.0];
  static List<String> _radiusLabels = <String>['1 cm', '1.5 cm', '2 cm'];
  static List<String> _directions = <String>['上', '下', '左', '右'];
  static String _pool = '口日月木火山水田目耳手足人大天小上下中不';
  static int _rounds = 8;

  final Random _random = Random();
  Timer? _timer;

  int _radiusIndex = 0;
  int _peakIndex = 0;
  int _round = 0;
  int _correct = 0;
  Map<String, String> _letters = <String, String>{};
  String? _askDirection;
  List<String>? _options;
  bool _showing = false;
  bool _asking = false;
  String _feedback = '';

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// 1cm ≈ 38 逻辑像素（160dpi 基准），按设备像素密度微调。
  double get _cmToPx {
    final double dpr = MediaQuery.of(context).devicePixelRatio;
    return 38.0 * (dpr / 2.0).clamp(0.8, 1.4);
  }

  void _newRound() {
    _timer?.cancel();
    _letters = <String, String>{};
    for (final String dir in _directions) {
      _letters[dir] = _pool[_random.nextInt(_pool.length)];
    }
    setState(() {
      _showing = true;
      _asking = false;
      _askDirection = null;
      _options = null;
      _feedback = '';
    });

    _timer = Timer(Duration(milliseconds: 1200), () {
      if (!mounted) return;
      final String ask = _directions[_random.nextInt(_directions.length)];
      final String answer = _letters[ask]!;
      final List<String> distractors = <String>[];
      while (distractors.length < 2) {
        final String candidate = _pool[_random.nextInt(_pool.length)];
        if (candidate != answer && !distractors.contains(candidate)) {
          distractors.add(candidate);
        }
      }
      final List<String> options = <String>[answer, ...distractors]..shuffle();
      setState(() {
        _showing = false;
        _asking = true;
        _askDirection = ask;
        _options = options;
      });
    });
  }

  void _answer(String value) {
    if (!_asking || _askDirection == null) return;
    final bool correct = value == _letters[_askDirection];
    setState(() {
      _round++;
      if (correct) {
        _correct++;
        if (_radiusIndex < _radiusCm.length - 1) _radiusIndex++;
        if (_radiusIndex > _peakIndex) _peakIndex = _radiusIndex;
        _feedback = '对！范围扩到 ${_radiusLabels[_radiusIndex]}';
      } else {
        if (_radiusIndex > 0) _radiusIndex--;
        _feedback = '${_askDirection}方是「${_letters[_askDirection]}」，退回 ${_radiusLabels[_radiusIndex]}';
      }
      _asking = false;
    });

    if (_round >= _rounds) {
      _finish();
      return;
    }
    _timer = Timer(Duration(milliseconds: 500), () {
      if (mounted) _newRound();
    });
  }

  Future<void> _finish() async {
    _timer?.cancel();
    final double score = _radiusCm[_peakIndex];
    await submitTrainingResult(
      context,
      exerciseId: 'fixed_gaze',
      score: score,
      durationSec: _rounds * 2,
      title: '固定点凝视完成',
      scoreText: '${score.toStringAsFixed(1)} cm',
      details: <String>[
        '辨认正确 $_correct / $_rounds 次',
        '最大清晰范围 ${_radiusLabels[_peakIndex]}',
        '眼球保持不动，用余光辨认四周文字',
      ],
      onRetry: () {
        _reset();
        _newRound();
      },
    );
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _radiusIndex = 0;
      _peakIndex = 0;
      _round = 0;
      _correct = 0;
      _showing = false;
      _asking = false;
      _askDirection = null;
      _options = null;
      _feedback = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final double radiusPx = _radiusCm[_radiusIndex] * _cmToPx;
    return Scaffold(
      appBar: AppBar(title: Text('固定点凝视')),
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
                icon: Icons.gps_fixed_rounded,
                color: AppTheme.fixedGaze,
                title: '目标：眼球不动，余光变宽',
                description:
                    '盯住中心字别动，用余光辨认上下左右的字。答对就把范围往外扩一档。',
              ),
              SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '当前范围 ${_radiusLabels[_radiusIndex]}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.fixedGaze,
                    ),
                  ),
                  Text(
                    '${_round + (_asking ? 0 : 1)} / $_rounds 轮',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Container(
                height: Responsive.scale(context, 300),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    // 中心注视点
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppTheme.tint(AppTheme.fixedGaze),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.fixedGaze,
                          width: 2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '定',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.fixedGaze,
                        ),
                      ),
                    ),
                    if (_showing) ...<Widget>[
                      _buildPeripheral(
                        _letters['上'] ?? '',
                        Alignment(0, -radiusPx / 150),
                      ),
                      _buildPeripheral(
                        _letters['下'] ?? '',
                        Alignment(0, radiusPx / 150),
                      ),
                      _buildPeripheral(
                        _letters['左'] ?? '',
                        Alignment(-radiusPx / 150, 0),
                      ),
                      _buildPeripheral(
                        _letters['右'] ?? '',
                        Alignment(radiusPx / 150, 0),
                      ),
                    ],
                    if (!_showing && !_asking)
                      Text(
                        '点「开始」盯住中心',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 16),
              if (_asking)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      '刚才 ${_askDirection}方的字是？',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: _options!.map<Widget>((String option) {
                        return Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: SizedBox(
                            width: 64,
                            height: 52,
                            child: OutlinedButton(
                              onPressed: () => _answer(option),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: AppTheme.fixedGaze,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                option,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.fixedGaze,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                )
              else
                SizedBox(height: 64),
              SizedBox(height: 10),
              Text(
                _feedback,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.fixedGaze,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Spacer(),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _round / _rounds,
                  minHeight: 8,
                  backgroundColor: AppTheme.divider,
                  color: AppTheme.fixedGaze,
                ),
              ),
              SizedBox(height: 16),
              if (!_showing && !_asking)
                ActionButton(
                  label: _round > 0 ? '继续' : '开始凝视',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.fixedGaze,
                  onPressed: _newRound,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPeripheral(String letter, Alignment alignment) {
    return Align(
      alignment: alignment,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppTheme.tint(AppTheme.fixedGaze),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          letter,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppTheme.fixedGaze,
          ),
        ),
      ),
    );
  }
}
