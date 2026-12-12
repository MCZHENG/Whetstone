import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 词对联想：学 5 对词并编夸张画面，测试时给左词选右词，连做 3 轮。
class PairAssocPage extends StatefulWidget {
  PairAssocPage({super.key});

  @override
  State<PairAssocPage> createState() => _PairAssocPageState();
}

List<String> _leftPool = <String>[
  '大象', '火箭', '面包', '老虎', '气球', '钢琴',
  '企鹅', '蜗牛', '吉他', '熊猫', '骆驼', '灯塔',
];

List<String> _rightPool = <String>[
  '月亮', '雨伞', '图书馆', '咖啡', '滑梯', '邮筒',
  '风筝', '西瓜', '梯子', '闹钟', '手套', '钢琴课',
];

enum _Phase { idle, studying, testing }

class _PairAssocPageState extends State<PairAssocPage> {
  final Random _random = Random();
  Timer? _timer;

  _Phase _phase = _Phase.idle;
  int _round = 1;
  int _correct = 0;
  int _roundScore = 0;
  List<int> _roundHits = <int>[];

  List<MapEntry<String, String>> _pairs = <MapEntry<String, String>>[];
  int _secondsLeft = 20;
  int _questionIndex = 0;
  List<String> _options = <String>[];
  int? _picked;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    setState(() {
      _round = 1;
      _correct = 0;
      _roundHits = <int>[];
      _phase = _Phase.idle;
    });
    _newRound();
  }

  void _newRound() {
    final List<String> lefts = List<String>.of(_leftPool)..shuffle(_random);
    final List<String> rights = List<String>.of(_rightPool)..shuffle(_random);
    setState(() {
      _pairs = List<MapEntry<String, String>>.generate(
        5,
        (int i) => MapEntry<String, String>(lefts[i], rights[i]),
      );
      _secondsLeft = 20;
      _questionIndex = 0;
      _picked = null;
      _roundScore = 0;
      _phase = _Phase.studying;
    });
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), (Timer t) {
      if (!mounted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) _beginTest();
    });
  }

  void _beginTest() {
    _timer?.cancel();
    setState(() {
      _phase = _Phase.testing;
      _questionIndex = 0;
      _picked = null;
    });
    _makeOptions();
  }

  void _makeOptions() {
    final String answer = _pairs[_questionIndex].value;
    final List<String> others = _pairs
        .map((MapEntry<String, String> p) => p.value)
        .where((String v) => v != answer)
        .toList()
      ..shuffle(_random);
    setState(() {
      _options = <String>[answer, ...others.take(3)]..shuffle(_random);
      _picked = null;
    });
  }

  void _pick(String option) {
    if (_picked != null) return;
    final bool right = option == _pairs[_questionIndex].value;
    setState(() {
      _picked = _options.indexOf(option);
      if (right) {
        _correct++;
        _roundScore++;
      }
    });
    Timer(Duration(milliseconds: 600), () {
      if (!mounted) return;
      if (_questionIndex < _pairs.length - 1) {
        setState(() => _questionIndex++);
        _makeOptions();
      } else {
        _roundHits.add(_roundScore);
        if (_round < 3) {
          setState(() => _round++);
          _newRound();
        } else {
          _finish();
        }
      }
    });
  }

  Future<void> _finish() async {
    _timer?.cancel();
    await submitTrainingResult(
      context,
      exerciseId: 'pair_assoc',
      score: _correct.toDouble(),
      // 答对对数 vs 总题数 15（3 轮 × 5 对）是两个独立维度。
      accuracy: _correct / 15 * 100,
      // 3 轮 × 20 秒记忆 + 15 题 × 约 3 秒作答。
      durationSec: 3 * 20 + 15 * 3,
      title: '词对联想完成',
      scoreText: '$_correct / 15 对',
      details: <String>[
        '三轮命中：${_roundHits.join(' / ')}',
        '编码的秘诀是把词对变成夸张、动态、多感官的画面',
        '漏掉的多半是画面不够离谱——越荒诞越好记',
      ],
      onRetry: () {
        _reset();
        _start();
      },
    );
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _phase = _Phase.idle;
      _round = 1;
      _correct = 0;
      _roundScore = 0;
      _roundHits = <int>[];
      _pairs = <MapEntry<String, String>>[];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('词对联想')),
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
                icon: Icons.link_rounded,
                color: AppTheme.pair,
                title: '抽象难记，画面好挂',
                description:
                    '大脑擅长记画面与位置，不擅长记抽象符号。学词对时给每对编一个离谱画面：大象坐沙发比「记沙发」好记十倍。',
              ),
              SizedBox(height: 18),
              if (_phase == _Phase.idle)
                _buildIdle()
              else if (_phase == _Phase.studying)
                _buildStudy()
              else
                _buildTest(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIdle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: <Widget>[
              Text(
                '3 轮 × 5 对词',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '每轮：20 秒记 5 对词（边记边编画面）→ 测试给左词选右词。',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _start,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.pair,
            foregroundColor: Colors.white,
            minimumSize: Size(0, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: Icon(Icons.play_arrow_rounded),
          label: Text('开始第 1 轮'),
        ),
      ],
    );
  }

  Widget _buildStudy() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: <Widget>[
              Text(
                '第 $_round 轮 · $_secondsLeft 秒',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.pair,
                ),
              ),
              SizedBox(height: 4),
              Text(
                '给每对编一个夸张画面再往下看',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 16),
              ..._pairs.map<Widget>((MapEntry<String, String> p) {
                return Container(
                  margin: EdgeInsets.only(bottom: 10),
                  padding:
                      EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.tint(AppTheme.pair),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        p.key,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.pair,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      Text(
                        p.value,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.pair,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _beginTest,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.pair,
            foregroundColor: Colors.white,
            minimumSize: Size(0, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: Icon(Icons.arrow_forward_rounded),
          label: Text('记好了，开始测试'),
        ),
      ],
    );
  }

  Widget _buildTest() {
    final MapEntry<String, String> current = _pairs[_questionIndex];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: <Widget>[
              Text(
                '第 $_round 轮 · 第 ${_questionIndex + 1} / 5 题',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 10),
              Text(
                current.key,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.pair,
                ),
              ),
              SizedBox(height: 4),
              Text(
                '刚才和它配对的是？',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 16),
        ...List<Widget>.generate(_options.length, (int i) {
          final bool isAnswer = _options[i] == current.value;
          final bool chosen = _picked == i;
          Color bg = AppTheme.surface;
          Color border = AppTheme.divider;
          if (_picked != null && isAnswer) {
            bg = AppTheme.tint(Colors.green);
            border = Colors.green;
          } else if (chosen) {
            bg = AppTheme.tint(Colors.red);
            border = Colors.red;
          }
          return Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: OutlinedButton(
              onPressed: _picked == null ? () => _pick(_options[i]) : null,
              style: OutlinedButton.styleFrom(
                backgroundColor: bg,
                side: BorderSide(color: border, width: 1.4),
                minimumSize: Size(0, 54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                _options[i],
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
          );
        }),
        SizedBox(height: 6),
        Text(
          '累计命中 $_correct 对',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
