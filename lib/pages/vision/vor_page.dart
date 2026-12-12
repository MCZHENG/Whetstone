import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// VOR 节拍：盯住中间字，头按节拍左右摆，字保持清晰。
/// 说明：APP 只做节拍引导与计时，头是否真的在动由用户自己掌握。
class VorPage extends StatefulWidget {
  VorPage({super.key});

  @override
  State<VorPage> createState() => _VorPageState();
}

class _VorPageState extends State<VorPage> {
  static List<int> _tempos = <int>[60, 90, 120];
  static List<int> _durations = <int>[60, 90, 120];

  Timer? _timer;
  Timer? _countdown;
  int _tempoIndex = 1;
  int _durationIndex = 0;
  int _remaining = 60;
  int _beat = 0;
  bool _running = false;
  bool _finished = false;
  bool _paused = false;

  @override
  void dispose() {
    _timer?.cancel();
    _countdown?.cancel();
    super.dispose();
  }

  void _start() {
    _remaining = _durations[_durationIndex];
    _beat = 0;
    _finished = false;
    _running = true;
    _paused = false;
    setState(() {});

    _timer?.cancel();
    _countdown?.cancel();
    _timer = Timer.periodic(
      Duration(milliseconds: 60000 ~/ _tempos[_tempoIndex]),
      (Timer t) {
        if (_paused || !mounted) return;
        setState(() => _beat++);
      },
    );
    _countdown = Timer.periodic(Duration(seconds: 1), (Timer t) {
      if (_paused || !mounted) return;
      setState(() => _remaining--);
      if (_remaining <= 0) _finish();
    });
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
  }

  void _reset() {
    _timer?.cancel();
    _countdown?.cancel();
    setState(() {
      _running = false;
      _finished = false;
      _paused = false;
      _remaining = _durations[_durationIndex];
      _beat = 0;
    });
  }

  Future<void> _finish() async {
    _timer?.cancel();
    _countdown?.cancel();
    setState(() {
      _running = false;
      _finished = true;
      _paused = false;
    });

    final int seconds = _durations[_durationIndex];
    await submitTrainingResult(
      context,
      exerciseId: 'vor',
      score: seconds.toDouble(),
      durationSec: seconds,
      title: 'VOR 节拍完成',
      scoreText: '$seconds s',
      details: <String>[
        '节拍 ${_tempos[_tempoIndex]} 次/分 · 左右各半拍',
        '共完成 $_beat 次摆动',
        '字糊了就放慢头速；眩晕立刻停',
      ],
      onRetry: _start,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool left = _beat.isEven;
    return Scaffold(
      appBar: AppBar(title: Text('VOR 节拍')),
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
                icon: Icons.front_hand_rounded,
                color: AppTheme.vor,
                title: '头动眼不动，让字保持清晰',
                description:
                    '盯住中间的字，头按箭头匀速左右摆约 20°。APP 只做节拍引导，头要真的动起来。',
              ),
              SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.tint(AppTheme.reaction),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '⚠ 眩晕、恶心、复视、头痛立即停。若动态视力突然下降或走路发飘，先就医，不要自行训练。',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppTheme.reaction,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SizedBox(height: 14),
              Text('节拍', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              SizedBox(height: 8),
              LevelSelector(
                labels: _tempos.map((int n) => '$n 次/分').toList(),
                selected: _tempoIndex,
                color: AppTheme.vor,
                onChanged: (int i) {
                  if (_running) return;
                  setState(() => _tempoIndex = i);
                },
              ),
              SizedBox(height: 10),
              Text('时长', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              SizedBox(height: 8),
              LevelSelector(
                labels: _durations.map((int n) => '$n 秒').toList(),
                selected: _durationIndex,
                color: AppTheme.vor,
                onChanged: (int i) {
                  if (_running) return;
                  setState(() {
                    _durationIndex = i;
                    _remaining = _durations[i];
                  });
                },
              ),
              Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Icon(
                    left ? Icons.arrow_back_rounded : Icons.arrow_back_ios_new_rounded,
                    size: left ? 52 : 32,
                    color: left ? AppTheme.vor : AppTheme.divider,
                  ),
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: AppTheme.tint(AppTheme.vor),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.vor, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '甲',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.vor,
                      ),
                    ),
                  ),
                  Icon(
                    !left ? Icons.arrow_forward_rounded : Icons.arrow_forward_ios_rounded,
                    size: !left ? 52 : 32,
                    color: !left ? AppTheme.vor : AppTheme.divider,
                  ),
                ],
              ),
              SizedBox(height: 16),
              Center(
                child: Text(
                  _finished ? '完成' : '${_remaining} 秒 · 摆动 $_beat 次',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              Spacer(),
              if (!_running && !_finished)
                ActionButton(
                  label: '开始节拍',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.vor,
                  onPressed: _start,
                )
              else if (_running)
                Column(
                  children: <Widget>[
                    TrainingControls(
                      paused: _paused,
                      color: AppTheme.vor,
                      onTogglePause: _togglePause,
                      onStop: _finish,
                    ),
                    TextButton.icon(
                      onPressed: _reset,
                      icon: Icon(Icons.refresh_rounded, size: 16),
                      label: Text('重置'),
                    ),
                  ],
                )
              else
                ActionButton(
                  label: '再来一次',
                  icon: Icons.refresh_rounded,
                  color: AppTheme.vor,
                  onPressed: _start,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
