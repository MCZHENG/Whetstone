import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 数字广度：顺背 / 倒背，答对升位、答错降位。
class DigitSpanPage extends StatefulWidget {
  DigitSpanPage({super.key});

  @override
  State<DigitSpanPage> createState() => _DigitSpanPageState();
}

class _DigitSpanPageState extends State<DigitSpanPage> {
  final Random _random = Random();
  final TextEditingController _controller = TextEditingController();
  Timer? _timer;

  bool _backward = false;
  int _length = 3;
  int _max = 0;
  String _current = '';
  int _revealed = 0;
  String _feedback = '';
  bool _showing = false;
  bool _awaitingInput = false;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _setMode(bool backward) {
    if (_showing || _awaitingInput) return;
    setState(() {
      _backward = backward;
      _length = 3;
      _max = 0;
      _feedback = '';
    });
  }

  void _new() {
    _timer?.cancel();
    _current = List<String>.generate(
      _length,
      (_) => _random.nextInt(10).toString(),
    ).join();
    _revealed = 0;
    _controller.clear();
    _feedback = '';
    setState(() {
      _showing = true;
      _awaitingInput = false;
    });
    // 每位数字展示 800ms。注意最后一个数字显示满一拍后才能进入输入阶段——
    // 原实现在同一个 tick 里 revealed++ 后立即切换，最后一位展示时长为 0。
    _timer = Timer.periodic(const Duration(milliseconds: 800), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_revealed < _length) {
        setState(() => _revealed++);
        if (_revealed >= _length) {
          // 全部数字已亮出，让最后一位再驻留一拍（800ms）。
          t.cancel();
          _timer = Timer(const Duration(milliseconds: 800), () {
            if (!mounted) return;
            setState(() {
              _showing = false;
              _awaitingInput = true;
            });
          });
        }
      }
    });
  }

  void _check() {
    if (!_awaitingInput) return;
    final String answer = _controller.text.trim().replaceAll(RegExp(r'\D'), '');
    if (answer.isEmpty) return;
    final String expected = _backward
        ? _current.split('').reversed.join()
        : _current;

    if (answer == expected) {
      setState(() {
        _length++;
        if (_length - 1 > _max) _max = _length - 1;
        _feedback = '正确！升到 $_length 位';
        _awaitingInput = false;
      });
      _timer = Timer(Duration(milliseconds: 700), () {
        if (mounted) _new();
      });
    } else {
      setState(() {
        _length = _length > 3 ? _length - 1 : 3;
        _feedback = '答案是 $expected · 降到 $_length 位';
        _awaitingInput = false;
      });
    }
  }

  Future<void> _finish() async {
    _timer?.cancel();
    final double score = _max.toDouble();
    await submitTrainingResult(
      context,
      exerciseId: 'digit_span',
      score: score,
      // 从 3 位起每升一位约需一轮，一轮展示+输入约 6 秒。
      durationSec: (_max - 2) * 6,
      title: '数字广度完成',
      scoreText: '$_max 位',
      details: <String>[
        '模式：${_backward ? '倒背' : '顺背'}',
        '倒背才真正调用工作记忆的中央执行',
        '答对升位、答错降位',
      ],
      onRetry: () {
        _reset();
        _new();
      },
    );
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _length = 3;
      _max = 0;
      _showing = false;
      _awaitingInput = false;
      _feedback = '';
    });
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('数字广度')),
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
                icon: Icons.numbers_rounded,
                color: AppTheme.digit,
                title: '顺背靠复述，倒背才练工作记忆',
                description:
                    '数字逐个出现，看完还原。答对升一位、答错降一位。状态不好时广度会掉一两位，别硬撑。',
              ),
              SizedBox(height: 16),
              LevelSelector(
                labels: <String>['顺背', '倒背'],
                selected: _backward ? 1 : 0,
                color: AppTheme.digit,
                onChanged: (int i) => _setMode(i == 1),
              ),
              SizedBox(height: 18),
              Container(
                height: 140,
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                alignment: Alignment.center,
                child: _showing
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List<Widget>.generate(_length, (int i) {
                          return Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              i < _revealed ? _current[i] : '·',
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: i < _revealed
                                    ? AppTheme.digit
                                    : AppTheme.divider,
                              ),
                            ),
                          );
                        }),
                      )
                    : Text(
                        _awaitingInput ? '该你还原了' : '点「出题」开始',
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.textSecondary,
                        ),
                      ),
              ),
              SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '当前 $_length 位',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '最高 $_max 位',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.digit,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: _awaitingInput,
                      keyboardType: TextInputType.number,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      onSubmitted: (_) => _check(),
                      decoration: InputDecoration(
                        hintText: '输入还原的数字',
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
                    onPressed: _awaitingInput ? _check : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.digit,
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
              Text(
                _feedback,
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.digit,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 16),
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
                      onPressed: _awaitingInput || _showing ? null : _new,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.digit,
                        foregroundColor: Colors.white,
                        minimumSize: Size(0, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: Icon(Icons.play_arrow_rounded),
                      label: Text('出题'),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              if (_max >= 3)
                TextButton(onPressed: _finish, child: Text('结束并查看成绩')),
            ],
          ),
        ),
      ),
    );
  }
}
