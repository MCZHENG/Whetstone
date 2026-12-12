import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

class MathPage extends StatefulWidget {
  MathPage({super.key});

  @override
  State<MathPage> createState() => _MathPageState();
}

class _MathPageState extends State<MathPage> {
  static int durationSeconds = 60;

  final Random _random = Random();
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  Timer? _timer;
  int _remaining = durationSeconds;
  int _correct = 0;
  int _wrong = 0;
  int _a = 0;
  int _b = 0;
  int _answer = 0;
  String _operator = '+';
  String _feedback = '';
  bool _started = false;
  bool _finished = false;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _generate() {
    switch (_random.nextInt(4)) {
      case 0:
        _a = 10 + _random.nextInt(90);
        _b = 10 + _random.nextInt(90);
        _answer = _a + _b;
        _operator = '+';
        break;
      case 1:
        _a = 20 + _random.nextInt(80);
        _b = 1 + _random.nextInt(_a - 1);
        _answer = _a - _b;
        _operator = '−';
        break;
      case 2:
        _a = 2 + _random.nextInt(11);
        _b = 2 + _random.nextInt(11);
        _answer = _a * _b;
        _operator = '×';
        break;
      default:
        _b = 2 + _random.nextInt(11);
        _answer = 2 + _random.nextInt(11);
        _a = _b * _answer;
        _operator = '÷';
        break;
    }
    _controller.clear();
  }

  void _start() {
    _correct = 0;
    _wrong = 0;
    _remaining = durationSeconds;
    _feedback = '';
    _generate();
    _started = true;
    _finished = false;
    _paused = false;

    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), (Timer timer) {
      if (_paused || !mounted) return;
      setState(() => _remaining--);
      if (_remaining <= 0) {
        _finish();
      }
    });

    setState(() {});
    _focusNode.requestFocus();
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
  }

  void _submit() {
    if (!_started || _finished || _paused) return;
    final int? value = int.tryParse(_controller.text.trim());
    if (value == null) return;

    final bool correct = value == _answer;
    setState(() {
      if (correct) {
        _correct++;
        _feedback = '正确！';
      } else {
        _wrong++;
        _feedback = '答错了，答案是 $_answer';
      }
    });

    _generate();
    _focusNode.requestFocus();
  }

  Future<void> _finish() async {
    _timer?.cancel();
    _focusNode.unfocus();
    setState(() {
      _finished = true;
      _paused = false;
    });

    final int total = _correct + _wrong;
    final double accuracy = total == 0 ? 0 : _correct / total * 100;
    // M-16：准确率 <70% 的成绩不计入最佳（防止乱按刷分）
    await submitTrainingResult(
      context,
      exerciseId: 'math',
      score: _correct.toDouble(),
      accuracy: accuracy,
      minAccuracy: 70,
      durationSec: durationSeconds,
      title: '60 秒挑战结束',
      scoreText: findExercise('math')!.formatScore(_correct.toDouble()),
      details: <String>[
        '答对 $_correct 题，答错 $_wrong 题',
        '正确率 ${accuracy.toStringAsFixed(1)}%',
      ],
      onRetry: _start,
    );
  }

  @override
  Widget build(BuildContext context) {
    final double progress = _remaining / durationSeconds;
    return Scaffold(
      appBar: AppBar(title: Text(findExercise('math')!.title)),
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
                icon: Icons.calculate_rounded,
                color: AppTheme.math,
                title: '规则：60 秒答对尽量多',
                description:
                    '输入答案后按回车或点提交。答错会公布正确答案，然后自动出下一题。',
              ),
              SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '剩余时间',
                    style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  Countdown(seconds: _remaining, color: AppTheme.math),
                ],
              ),
              SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: AppTheme.divider,
                  color: AppTheme.math,
                ),
              ),
              SizedBox(height: 22),
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 34),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Color(0x0A1F2430),
                      blurRadius: 14,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      '$_a $_operator $_b = ?',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 18),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      enabled: _started && !_finished && !_paused,
                      keyboardType: TextInputType.number,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.allow(RegExp(r'-?\d*')),
                      ],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: '输入答案',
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
                      onPressed: _started && !_finished && !_paused ? _submit : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.math,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text('提交'),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              SizedBox(
                height: 20,
                child: Text(
                  _feedback,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.math,
                  ),
                ),
              ),
              SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text('答对 $_correct 题', style: TextStyle(fontSize: 13, color: AppTheme.tap)),
                  SizedBox(width: 18),
                  Text('答错 $_wrong 题', style: TextStyle(fontSize: 13, color: AppTheme.reaction)),
                ],
              ),
              SizedBox(height: 20),
              if (!_started)
                ActionButton(
                  label: '开始 60 秒挑战',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.math,
                  onPressed: _start,
                )
              else
                TrainingControls(
                  paused: _paused,
                  color: AppTheme.math,
                  onTogglePause: _togglePause,
                  onStop: _finish,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
