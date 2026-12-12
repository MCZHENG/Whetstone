import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 动态视标：光点沿折线移动，途中闪现字符，看清后输入核对。
///
/// 两个独立难度维度（修复前「速度档」只显示、不参与计时，是伪难度）：
/// - 速度档：控制光点沿折线走完全程的总时长（越快越短）；
/// - 闪现档：控制字符在移动途中「可见」的时长占比（短闪现只在轨迹中段亮起）。
/// 二者叠加才是真正的动态视力负荷，而非单纯手忙脚乱。

/// 速度档每档的「全程时长」倍率（慢→快）。
const List<double> dynamicTargetSpeedFactor = <double>[1.35, 1.0, 0.72];

/// 闪现档每档的「可见时长占比」（长→短）。
const List<double> dynamicTargetVisibleRatio = <double>[0.72, 0.48, 0.28];

/// 全程时长基准（毫秒）：与闪现档无关，只由速度档决定。
const int dynamicTargetBaseDurationMs = 1200;

/// 一靶的总时长（毫秒）：固定基准 × 速度倍率。
/// 与闪现档彻底解耦——闪现档只控制可见窗口占比，二者是两个独立维度。
int dynamicTargetTotalMs(int speed) =>
    (dynamicTargetBaseDurationMs *
            dynamicTargetSpeedFactor[
                speed.clamp(0, dynamicTargetSpeedFactor.length - 1)])
        .round();

/// 字符可见窗口在全程中的起止比例：居中显示，占 [visibleRatio]。
/// 短闪现只在轨迹中段亮起，前后不可见，逼迫眼睛「抓住瞬间」。
({double start, double end}) dynamicTargetVisibleWindow(double visibleRatio) {
  final double r = visibleRatio.clamp(0.0, 1.0);
  return (start: (1 - r) / 2, end: (1 + r) / 2);
}

class DynamicTargetPage extends StatefulWidget {
  DynamicTargetPage({super.key});

  @override
  State<DynamicTargetPage> createState() => _DynamicTargetPageState();
}

class _DynamicTargetPageState extends State<DynamicTargetPage> {
  static String _pool = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static List<String> _speedLabels = <String>['慢', '中', '快'];
  static List<String> _flashLabels = <String>['长', '中', '短'];

  final Random _random = Random();
  final TextEditingController _controller = TextEditingController();
  Timer? _timer;

  int _speed = 1;
  int _flash = 1;
  String _target = '';
  double _progress = 0;
  bool _showing = false;
  bool _awaitingInput = false;
  int _correct = 0;
  int _total = 0;
  int _streak = 0;
  String _feedback = '';
  bool _paused = false;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _newTarget() {
    _timer?.cancel();
    _paused = false;
    _target = _pool[_random.nextInt(_pool.length)];
    _progress = 0;
    _controller.clear();
    _feedback = '';
    setState(() {
      _showing = true;
      _awaitingInput = false;
    });

    final int totalMs = dynamicTargetTotalMs(_speed);
    _timer = Timer.periodic(Duration(milliseconds: 30), (Timer t) {
      if (_paused || !mounted) return;
      setState(() => _progress = (_progress + 30 / totalMs).clamp(0.0, 1.0));
      if (_progress >= 1) {
        _timer?.cancel();
        setState(() {
          _showing = false;
          _awaitingInput = true;
        });
      }
    });
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
  }

  void _check() {
    if (!_awaitingInput || _paused) return;
    final String answer = _controller.text.trim().toUpperCase();
    if (answer.isEmpty) return;
    final bool correct = answer == _target;
    setState(() {
      _total++;
      if (correct) {
        _correct++;
        _streak++;
        _feedback = '正确！连对 $_streak 次';
      } else {
        _streak = 0;
        _feedback = '正确答案是 $_target';
      }
      _awaitingInput = false;
    });
  }

  Future<void> _finish() async {
    _timer?.cancel();
    setState(() => _paused = false);
    final double accuracy = _total == 0 ? 0 : _correct / _total * 100;
    await submitTrainingResult(
      context,
      exerciseId: 'dynamic_target',
      score: accuracy,
      durationSec: (_total * dynamicTargetTotalMs(_speed) / 1000).round(),
      title: '动态视标完成',
      scoreText: '${accuracy.round()} %',
      details: <String>[
        '答对 $_correct / $_total · 连对 $_streak 次',
        '${_speedLabels[_speed]}速（全程 ${dynamicTargetTotalMs(_speed)}ms）· '
            '${_flashLabels[_flash]}闪现（可见 ${(dynamicTargetVisibleRatio[_flash] * 100).round()}%）',
        '短闪现正确率目标 ≥70%',
      ],
      onRetry: () {
        _reset();
        _newTarget();
      },
    );
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _correct = 0;
      _total = 0;
      _streak = 0;
      _showing = false;
      _awaitingInput = false;
      _feedback = '';
      _paused = false;
    });
    _controller.clear();
  }

  double get _dotX => -0.85 + 1.7 * _progress;
  double get _dotY => _progress < 0.5
      ? -0.5 + 1.0 * _progress
      : 0.0 - 1.0 * (_progress - 0.5);

  /// 当前是否处于字符可见窗口内（闪现档真正生效）。
  bool get _charVisible {
    final ({double start, double end}) w =
        dynamicTargetVisibleWindow(dynamicTargetVisibleRatio[_flash]);
    return _progress >= w.start && _progress <= w.end;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('动态视标')),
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
                icon: Icons.gps_off_rounded,
                color: AppTheme.dynamicTarget,
                title: '移动中辨字 · 动态视力核心练法',
                description:
                    '光点沿折线移动，途中闪现字符。看清后输入核对。短闪现正确率目标 ≥70%。',
              ),
              SizedBox(height: 10),
              const SafetyNotice(),
              SizedBox(height: 14),
              LevelSelector(
                labels: _speedLabels,
                selected: _speed,
                color: AppTheme.dynamicTarget,
                onChanged: (int i) {
                  if (_showing) return;
                  setState(() => _speed = i);
                },
              ),
              SizedBox(height: 10),
              LevelSelector(
                labels: _flashLabels,
                selected: _flash,
                color: AppTheme.dynamicTarget,
                onChanged: (int i) {
                  if (_showing) return;
                  setState(() => _flash = i);
                },
              ),
              SizedBox(height: 16),
              Container(
                height: Responsive.scale(context, 220),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: _showing
                    ? Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          Align(
                            alignment: Alignment(_dotX, _dotY),
                            child: Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: AppTheme.tint(AppTheme.dynamicTarget),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: _charVisible
                                  ? Text(
                                      _target,
                                      style: TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.dynamicTarget,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ],
                      )
                    : Center(
                        child: Text(
                          _awaitingInput ? '刚才是什么字？' : '点「出新目标」',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
              ),
              SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: _awaitingInput && !_paused,
                      textCapitalization: TextCapitalization.characters,
                      onSubmitted: (_) => _check(),
                      decoration: InputDecoration(
                        hintText: '输入看到的字符',
                        filled: true,
                        fillColor: AppTheme.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: AppTheme.divider),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  FilledButton(
                    onPressed: _awaitingInput && !_paused ? _check : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.dynamicTarget,
                      foregroundColor: Colors.white,
                      minimumSize: Size(70, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text('核对'),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Text(_feedback,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.dynamicTarget,
                    fontWeight: FontWeight.w600,
                  )),
              Text('答对 $_correct / $_total · 连对 $_streak',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  )),
              Spacer(),
              if (!_showing && !_awaitingInput)
                ActionButton(
                  label: '出新目标',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.dynamicTarget,
                  onPressed: _newTarget,
                )
              else
                TrainingControls(
                  paused: _paused,
                  color: AppTheme.dynamicTarget,
                  onTogglePause: _togglePause,
                  onStop: _finish,
                ),
              if (!_showing && !_awaitingInput && _total >= 5)
                AnswerButton(
                  label: '结束并查看成绩',
                  kind: AnswerKind.neutral,
                  onPressed: _finish,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
