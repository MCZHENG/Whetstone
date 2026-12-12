import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 视幅闪示：字符短暂闪现后回忆，练一眼成块。
class SpanFlashPage extends StatefulWidget {
  SpanFlashPage({super.key});

  @override
  State<SpanFlashPage> createState() => _SpanFlashPageState();
}

class _SpanFlashPageState extends State<SpanFlashPage> {
  static List<int> _lengths = <int>[3, 4, 5, 6, 7];
  static List<double> _durations = <double>[0.8, 0.5, 0.3];
  static int _targetStreak = 5;

  final Random _random = Random();
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  Timer? _timer;

  int _lengthIndex = 0;
  int _durationIndex = 0;
  String _target = '';
  int _streak = 0;
  int _bestStreak = 0;
  int _rounds = 0;
  bool _showing = false;
  bool _awaitingInput = false;
  String _feedback = '';

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _generate() {
    String pool = '0123456789';
    _target = List<String>.generate(
      _lengths[_lengthIndex],
      (int i) => pool[_random.nextInt(pool.length)],
    ).join();
    _controller.clear();
    _feedback = '';
  }

  void _flash() {
    _generate();
    setState(() {
      _showing = true;
      _awaitingInput = false;
    });
    _timer?.cancel();
    _timer = Timer(
      Duration(milliseconds: (_durations[_durationIndex] * 1000).round()),
      () {
        if (!mounted) return;
        setState(() {
          _showing = false;
          _awaitingInput = true;
        });
        _focus.requestFocus();
      },
    );
  }

  void _check() {
    if (!_awaitingInput) return;
    final String answer = _controller.text.trim();
    if (answer.isEmpty) return;

    final bool correct = answer == _target;
    setState(() {
      _rounds++;
      if (correct) {
        _streak++;
        if (_streak > _bestStreak) _bestStreak = _streak;
        _feedback = '正确！连对 $_streak 次';
      } else {
        _streak = 0;
        _feedback = '正确答案是 $_target';
      }
    });

    if (_streak >= _targetStreak) {
      _finish();
      return;
    }
    _timer = Timer(Duration(milliseconds: 600), () {
      if (mounted) _flash();
    });
  }

  Future<void> _finish() async {
    _timer?.cancel();
    final double score = (_lengthIndex + 1).toDouble();
    await submitTrainingResult(
      context,
      exerciseId: 'span_flash',
      score: score,
      durationSec: _rounds * 3,
      title: '视幅闪示完成',
      scoreText: '${_lengths[_lengthIndex]} 字档',
      details: <String>[
        '连续正确 $_streak 次（目标 $_targetStreak）',
        '闪现时长 ${_durations[_durationIndex]} 秒',
        '本轮共作答 $_rounds 次',
      ],
      onRetry: () {
        _reset();
        _flash();
      },
    );
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _streak = 0;
      _bestStreak = 0;
      _rounds = 0;
      _showing = false;
      _awaitingInput = false;
      _feedback = '';
    });
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('视幅闪示')),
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
                icon: Icons.flashlight_on_rounded,
                color: AppTheme.flash,
                title: '目标：一眼成块，不逐字读',
                description:
                    '字符只闪一下，试着整团看进去再回忆。连对 $_targetStreak 次就把字数或时长调高一档。',
              ),
              SizedBox(height: 10),
              const SafetyNotice(),
              SizedBox(height: 18),
              Text('每次字数',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              SizedBox(height: 8),
              LevelSelector(
                labels: _lengths.map((int n) => '$n 字').toList(),
                selected: _lengthIndex,
                color: AppTheme.flash,
                onChanged: (int i) {
                  if (_awaitingInput) return;
                  setState(() => _lengthIndex = i);
                },
              ),
              SizedBox(height: 14),
              Text('闪现时长',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              SizedBox(height: 8),
              LevelSelector(
                labels: _durations.map((double d) => '$d s').toList(),
                selected: _durationIndex,
                color: AppTheme.flash,
                onChanged: (int i) {
                  if (_awaitingInput) return;
                  setState(() => _durationIndex = i);
                },
              ),
              SizedBox(height: 20),
              Container(
                height: 150,
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                alignment: Alignment.center,
                child: _showing
                    ? Text(
                        _target,
                        style: TextStyle(
                          fontSize: 46,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 8,
                          color: AppTheme.flash,
                        ),
                      )
                    : Text(
                        _awaitingInput ? '刚才是什么？' : '点「闪示」开始',
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.textSecondary,
                        ),
                      ),
              ),
              SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focus,
                      enabled: _awaitingInput,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _check(),
                      decoration: InputDecoration(
                        hintText: '输入刚看到的数字',
                        filled: true,
                        fillColor: AppTheme.surface,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: AppTheme.divider),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: AppTheme.divider),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  SizedBox(
                    height: 50,
                    child: FilledButton(
                      onPressed: _awaitingInput ? _check : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.flash,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text('核对'),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10),
              Text(
                _feedback,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.flash,
                ),
              ),
              SizedBox(height: 6),
              Text(
                '连续正确 $_streak / $_targetStreak · 本轮最高 $_bestStreak',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 18),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _reset,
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
                      onPressed: _awaitingInput ? null : _flash,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.flash,
                        foregroundColor: Colors.white,
                        minimumSize: Size(0, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: Icon(Icons.flashlight_on_rounded),
                      label: Text('闪示'),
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
}
