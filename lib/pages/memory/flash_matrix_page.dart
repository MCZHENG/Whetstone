import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 闪现矩阵：Sperling 部分报告范式，闪现后只报指定一行。
class FlashMatrixPage extends StatefulWidget {
  FlashMatrixPage({super.key});

  @override
  State<FlashMatrixPage> createState() => _FlashMatrixPageState();
}

class _FlashMatrixPageState extends State<FlashMatrixPage> {
  static List<int> _sizes = <int>[3, 4];
  static List<double> _durations = <double>[0.4, 0.2, 0.1];

  final Random _random = Random();
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  Timer? _timer;

  int _sizeIndex = 0;
  int _durationIndex = 0;
  late List<List<String>> _grid;
  int _promptRow = 0;
  int _rounds = 0;
  int _totalCorrect = 0;
  int _totalDigits = 0;
  bool _showing = false;
  bool _awaitingInput = false;
  String _feedback = '';

  @override
  void initState() {
    super.initState();
    _buildGrid();
  }

  void _buildGrid() {
    final int size = _sizes[_sizeIndex];
    _grid = List<List<String>>.generate(
      size,
      (_) => List<String>.generate(
        size,
        (_) => _random.nextInt(10).toString(),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _flash() {
    _buildGrid();
    _promptRow = _random.nextInt(_sizes[_sizeIndex]);
    _controller.clear();
    _feedback = '';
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
    final String answer = _controller.text.trim().replaceAll(RegExp(r'\D'), '');
    if (answer.isEmpty) return;

    final String expected = _grid[_promptRow].join();
    int correct = 0;
    for (int i = 0; i < answer.length && i < expected.length; i++) {
      if (answer[i] == expected[i]) correct++;
    }

    setState(() {
      _rounds++;
      _totalCorrect += correct;
      _totalDigits += expected.length;
      _feedback = '第 ${_promptRow + 1} 行是 $expected · 对 $correct/${expected.length}';
      _awaitingInput = false;
    });
  }

  Future<void> _finish() async {
    _timer?.cancel();
    final double accuracy = _totalDigits == 0
        ? 0
        : _totalCorrect / _totalDigits * 100;
    await submitTrainingResult(
      context,
      exerciseId: 'flash_matrix',
      score: accuracy,
      // 每轮 = 闪现时长 + 约 5 秒输入时间。
      durationSec: (_rounds * (_durations[_durationIndex] + 5)).round(),
      title: '闪现矩阵完成',
      scoreText: '${accuracy.round()} %',
      details: <String>[
        '逐位正确 $_totalCorrect / $_totalDigits',
        '共 $_rounds 轮 · ${_sizes[_sizeIndex]}×${_sizes[_sizeIndex]} 矩阵',
        '闪现时长 ${_durations[_durationIndex]} 秒',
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
      _rounds = 0;
      _totalCorrect = 0;
      _totalDigits = 0;
      _showing = false;
      _awaitingInput = false;
      _feedback = '';
    });
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final int size = _sizes[_sizeIndex];
    return Scaffold(
      appBar: AppBar(title: Text('闪现矩阵')),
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
                icon: Icons.grid_on_rounded,
                color: AppTheme.matrix,
                title: '目标：那一瞬间的抓拍与精准提取',
                description:
                    '矩阵闪一下就消失，只报指定的那一行。看到的远多于能报告的——练的是快速转移与精准报告。',
              ),
              SizedBox(height: 16),
              Text('矩阵', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              SizedBox(height: 8),
              LevelSelector(
                labels: _sizes.map((int n) => '$n×$n').toList(),
                selected: _sizeIndex,
                color: AppTheme.matrix,
                onChanged: (int i) {
                  if (_awaitingInput) return;
                  setState(() => _sizeIndex = i);
                },
              ),
              SizedBox(height: 12),
              Text('闪现时长', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              SizedBox(height: 8),
              LevelSelector(
                labels: _durations.map((double d) => '$d s').toList(),
                selected: _durationIndex,
                color: AppTheme.matrix,
                onChanged: (int i) {
                  if (_awaitingInput) return;
                  setState(() => _durationIndex = i);
                },
              ),
              SizedBox(height: 18),
              Container(
                height: Responsive.scale(context, 220),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                alignment: Alignment.center,
                child: _showing
                    ? SizedBox(
                        width: 180,
                        height: 180,
                        child: GridView.count(
                          crossAxisCount: size,
                          physics: NeverScrollableScrollPhysics(),
                          children: _grid.expand((List<String> row) => row)
                              .map<Widget>((String digit) => Center(
                                    child: Text(
                                      digit,
                                      style: TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.matrix,
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                      )
                    : Text(
                        _awaitingInput ? '请报第 ${_promptRow + 1} 行' : '点「闪现」开始',
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.textSecondary,
                        ),
                      ),
              ),
              SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focus,
                      enabled: _awaitingInput,
                      keyboardType: TextInputType.number,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      onSubmitted: (_) => _check(),
                      decoration: InputDecoration(
                        hintText: '输入该行数字',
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
                      backgroundColor: AppTheme.matrix,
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
                  color: AppTheme.matrix,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '已练 $_rounds 轮 · 逐位正确 $_totalCorrect/$_totalDigits',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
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
                      onPressed: _awaitingInput ? null : _flash,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.matrix,
                        foregroundColor: Colors.white,
                        minimumSize: Size(0, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: Icon(Icons.flashlight_on_rounded),
                      label: Text('闪现'),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              if (_rounds >= 5)
                TextButton(onPressed: _finish, child: Text('结束并查看成绩')),
            ],
          ),
        ),
      ),
    );
  }
}
