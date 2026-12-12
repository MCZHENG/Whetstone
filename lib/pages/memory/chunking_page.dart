import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 组块挑战：同样 12 位数字，连排 vs 每 3 位分组，比谁记得多。
class ChunkingPage extends StatefulWidget {
  ChunkingPage({super.key});

  @override
  State<ChunkingPage> createState() => _ChunkingPageState();
}

class _ChunkingPageState extends State<ChunkingPage> {
  static int _length = 12;
  static int _groupSize = 3;

  final Random _random = Random();
  final TextEditingController _controller = TextEditingController();
  Timer? _timer;

  bool _grouped = false;
  String _current = '';
  bool _showing = false;
  bool _awaitingInput = false;
  int _plainBest = 0;
  int _groupBest = 0;
  String _feedback = '';

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _setMode(bool grouped) {
    if (_showing || _awaitingInput) return;
    setState(() => _grouped = grouped);
  }

  void _new() {
    _timer?.cancel();
    _current = List<String>.generate(
      _length,
      (_) => _random.nextInt(10).toString(),
    ).join();
    _controller.clear();
    _feedback = '';
    setState(() {
      _showing = true;
      _awaitingInput = false;
    });
    _timer = Timer(Duration(milliseconds: 800), () {
      if (!mounted) return;
      setState(() {
        _showing = false;
        _awaitingInput = true;
      });
    });
  }

  void _check() {
    if (!_awaitingInput) return;
    final String answer = _controller.text.trim().replaceAll(RegExp(r'\D'), '');
    if (answer.isEmpty) return;

    int correct = 0;
    for (int i = 0; i < answer.length && i < _current.length; i++) {
      if (answer[i] == _current[i]) correct++;
    }
    setState(() {
      _feedback = '正确答案 $_current · 对 $correct/$_length';
      if (_grouped) {
        if (correct > _groupBest) _groupBest = correct;
      } else {
        if (correct > _plainBest) _plainBest = correct;
      }
      _awaitingInput = false;
    });
  }

  Future<void> _finish() async {
    _timer?.cancel();
    final double score = _groupBest.toDouble();
    await submitTrainingResult(
      context,
      exerciseId: 'chunking',
      score: score,
      // 两种模式的最佳位数近似作答量，每位约 1 秒 + 基础 6 秒。
      durationSec: _plainBest + _groupBest + 6,
      title: '组块挑战完成',
      scoreText: '$_groupBest 位',
      details: <String>[
        '连排最佳 $_plainBest 位 · 分组最佳 $_groupBest 位',
        '分组多记 ${_groupBest - _plainBest} 位',
        '练的是编码策略，不是把容量练大',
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
      _showing = false;
      _awaitingInput = false;
      _plainBest = 0;
      _groupBest = 0;
      _feedback = '';
    });
    _controller.clear();
  }

  String get _display {
    if (!_grouped) return _current;
    final StringBuffer sb = StringBuffer();
    for (int i = 0; i < _current.length; i++) {
      if (i > 0 && i % _groupSize == 0) sb.write(' ');
      sb.write(_current[i]);
    }
    return sb.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('组块挑战')),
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
                icon: Icons.view_column_rounded,
                color: AppTheme.grouping,
                title: '同样 12 位，分组能多记几位？',
                description:
                    '连排和每 3 位分组各来一遍，亲手比一比。训练收益在编码策略，不是把工作记忆容量练大。',
              ),
              SizedBox(height: 16),
              LevelSelector(
                labels: <String>['连排', '每 3 位分组'],
                selected: _grouped ? 1 : 0,
                color: AppTheme.grouping,
                onChanged: (int i) => _setMode(i == 1),
              ),
              SizedBox(height: 18),
              Container(
                height: 120,
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                alignment: Alignment.center,
                child: _showing
                    ? Text(
                        _display,
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                          color: AppTheme.grouping,
                        ),
                      )
                    : Text(
                        _awaitingInput ? '该你还原了' : '点「出新串」开始',
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.textSecondary,
                        ),
                      ),
              ),
              SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text('连排最佳 $_plainBest 位',
                      style: TextStyle(fontSize: 13)),
                  Text('分组最佳 $_groupBest 位',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.grouping,
                        fontWeight: FontWeight.w700,
                      )),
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
                        hintText: '输入 12 位数字',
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
                      backgroundColor: AppTheme.grouping,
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
                  color: AppTheme.grouping,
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
                        backgroundColor: AppTheme.grouping,
                        foregroundColor: Colors.white,
                        minimumSize: Size(0, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: Icon(Icons.play_arrow_rounded),
                      label: Text('出新串'),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              if (_groupBest > 0)
                TextButton(onPressed: _finish, child: Text('结束并查看成绩')),
            ],
          ),
        ),
      ),
    );
  }
}
