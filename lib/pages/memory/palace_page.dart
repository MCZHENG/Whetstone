import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 宫殿桩位：把 5 件物品挂到固定路线的 5 个桩上，走一遍记住，再按桩取出。
List<String> _stations = <String>[
  '家门',
  '玄关鞋柜',
  '客厅沙发',
  '餐桌',
  '床头',
];

List<String> _itemPool = <String>[
  '打鸣的公鸡', '冒烟的水壶', '跳舞的雨靴', '发光的柠檬',
  '戴帽子的猫', '旋转的雨伞', '会说话的闹钟', '叠罗汉的面包',
  '骑车的企鹅', '喷火的辣椒', '抱枕头的鲸鱼', '戴眼镜的香蕉',
];

enum _Phase { idle, studying, testing }

/// 宫殿桩位训练页。
class PalacePage extends StatefulWidget {
  PalacePage({super.key});

  @override
  State<PalacePage> createState() => _PalacePageState();
}

class _PalacePageState extends State<PalacePage> {
  final Random _random = Random();
  Timer? _timer;

  _Phase _phase = _Phase.idle;
  List<String> _items = <String>[];
  int _secondsLeft = 25;
  int _questionIndex = 0;
  List<String> _options = <String>[];
  int? _picked;
  int _correct = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    final List<String> pool = List<String>.of(_itemPool)..shuffle(_random);
    setState(() {
      _items = pool.take(5).toList();
      _secondsLeft = 25;
      _questionIndex = 0;
      _correct = 0;
      _picked = null;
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
    });
    _makeOptions();
  }

  void _makeOptions() {
    final List<String> others = List<String>.of(_itemPool)
      ..removeWhere((String w) => _items.contains(w))
      ..shuffle(_random);
    setState(() {
      _options = <String>[..._items, ...others.take(2)]..shuffle(_random);
      _picked = null;
    });
  }

  void _pick(String option) {
    if (_picked != null) return;
    final bool right = option == _items[_questionIndex];
    setState(() {
      _picked = _options.indexOf(option);
      if (right) _correct++;
    });
    Timer(Duration(milliseconds: 700), () {
      if (!mounted) return;
      if (_questionIndex < _stations.length - 1) {
        setState(() => _questionIndex++);
        _makeOptions();
      } else {
        _finish();
      }
    });
  }

  Future<void> _finish() async {
    _timer?.cancel();
    await submitTrainingResult(
      context,
      exerciseId: 'palace',
      score: _correct.toDouble(),
      // 选对个数 vs 总题数 5 是两个独立维度。
      accuracy: _correct / 5 * 100,
      // 记忆阶段实际用时（25 秒倒计时）+ 5 桩 × 约 3 秒作答。
      durationSec: (25 - _secondsLeft) + 5 * 3,
      title: '宫殿桩位完成',
      scoreText: '$_correct / 5 个',
      details: <String>[
        '桩位：${_stations.join(' → ')}',
        '画面要求：夸张 · 动态 · 多感官',
        '睡前闭眼把路线再走一遍，顺序错就重走',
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
      _items = <String>[];
      _questionIndex = 0;
      _correct = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('宫殿桩位')),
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
                icon: Icons.home_rounded,
                color: AppTheme.palace,
                title: '把要记的东西，挂到熟悉的路线上',
                description:
                    '先用真实路线定桩：家门 → 玄关鞋柜 → 客厅沙发 → 餐桌 → 床头。给每个桩配一个离谱画面，走一遍就取一遍。',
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '这条路线就是你的宫殿',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 12),
              ..._stations.map<Widget>((String s) {
                return Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.place_rounded,
                        size: 18,
                        color: AppTheme.palace,
                      ),
                      SizedBox(width: 8),
                      Text(
                        s,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              }),
              SizedBox(height: 6),
              Text(
                '25 秒内记住 5 个桩上各挂了什么，然后按桩位取出。建议回头换成你自己的家或通勤路，效果翻倍。',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _start,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.palace,
            foregroundColor: Colors.white,
            minimumSize: Size(0, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: Icon(Icons.play_arrow_rounded),
          label: Text('摆放物品，开始记'),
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
                '$_secondsLeft 秒',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.palace,
                ),
              ),
              SizedBox(height: 4),
              Text(
                '在脑内走一遍路线，每桩都挂上画面',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 16),
              ...List<Widget>.generate(_stations.length, (int i) {
                return Container(
                  margin: EdgeInsets.only(bottom: 10),
                  padding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.tint(AppTheme.palace),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: <Widget>[
                      SizedBox(
                        width: 84,
                        child: Text(
                          '${i + 1}. ${_stations[i]}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _items[i],
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.palace,
                          ),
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
            backgroundColor: AppTheme.palace,
            foregroundColor: Colors.white,
            minimumSize: Size(0, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: Icon(Icons.arrow_forward_rounded),
          label: Text('走完了，按桩取出'),
        ),
      ],
    );
  }

  Widget _buildTest() {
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
                '第 ${_questionIndex + 1} / 5 桩',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 10),
              Text(
                _stations[_questionIndex],
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.palace,
                ),
              ),
              SizedBox(height: 4),
              Text(
                '这个桩位上挂的是什么？',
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
          final bool isAnswer = _options[i] == _items[_questionIndex];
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
                minimumSize: Size(0, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                _options[i],
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
          );
        }),
        SizedBox(height: 6),
        Text(
          '命中 $_correct / 5',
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
