import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 生成整体感知的 4 个数量选项：**必定包含正确答案**，其余取邻近值。
/// 抽成纯函数便于单测锁死「选项里一定找得到正确数量」这条不变量。
List<int> holisticOptionValues(int count, {int maxCount = 14}) {
  final Set<int> opts = <int>{count};
  int delta = 1;
  while (opts.length < 4) {
    final int up = count + delta;
    final int down = count - delta;
    if (up <= maxCount + 2) opts.add(up);
    if (opts.length < 4 && down >= 1) opts.add(down);
    delta++;
  }
  return opts.toList();
}

/// 4×4 图形方格的边长（正方形）：取容器可用宽高的较小值，保证 16 格
/// 全部落在可视区内——旧版用 `childAspectRatio:1` 让格子按宽度撑成正方形，
/// 高度不足时底部行被裁掉，出现「实际 4 个却只看到 1 个」的错觉。
double holisticGridSide(Size available) =>
    min(available.width, available.height);

/// 图形图标尺寸随方格缩放并限幅：小屏不低于 22、大屏不高于 44，
/// 保证任意屏幕下都能一眼看清且不会溢出格子。
double holisticIconSize(double side) => (side / 4 * 0.42).clamp(22.0, 44.0);

/// 整体感知：一组图形闪现约 0.3 秒，不逐个数、凭第一直觉回答数量。
/// 答对数量逐步增加（上限 14），练"一眼看一个面"的整体感知能力。
class HolisticPage extends StatefulWidget {
  HolisticPage({super.key});

  @override
  State<HolisticPage> createState() => _HolisticPageState();
}

class _HolisticPageState extends State<HolisticPage> {
  static const int _gridSize = 4; // 4×4 摆放格
  static const int _rounds = 10;
  static const int _flashMs = 320;
  static const int _minCount = 3;
  static const int _maxCount = 14;
  // 必须全部用「实心」图形：空心描边图标在深色细线下视觉重量太轻，
  // 会和浅色背景混在一起，用户以为没画出来（曾用 change_history 空心三角踩过坑）。
  static const List<IconData> _icons = <IconData>[
    Icons.circle_rounded,
    Icons.square_rounded,
    Icons.star_rounded,
  ];

  final Random _random = Random();
  Timer? _timer;

  int _round = 0;
  int _correct = 0;
  int _count = 4; // 本轮图形数量
  List<int>? _cells; // 每个图形占用的格子下标
  List<int>? _types; // 每个图形的形状类型
  bool _showing = false;
  bool _asking = false;
  List<int>? _options;
  String _feedback = '';

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startRound() {
    _timer?.cancel();
    // 随机挑格子 + 随机形状
    final List<int> pool = List<int>.generate(
      _gridSize * _gridSize,
      (int i) => i,
    )..shuffle(_random);
    _cells = pool.take(_count).toList();
    _types = List<int>.generate(
      _count,
      (int i) => _random.nextInt(_icons.length),
    );

    // 4 个选项：正确数量 + 3 个邻近干扰项（必定包含正确答案）。
    final List<int> optionList =
        holisticOptionValues(_count, maxCount: _maxCount)..shuffle(_random);

    setState(() {
      _showing = true;
      _asking = false;
      _options = optionList;
      _feedback = '';
    });

    _timer = Timer(const Duration(milliseconds: _flashMs), () {
      if (!mounted) return;
      setState(() {
        _showing = false;
        _asking = true;
      });
    });
  }

  void _answer(int value) {
    if (!_asking) return;
    final bool correct = value == _count;
    setState(() {
      _round++;
      if (correct) {
        _correct++;
        if (_count < _maxCount) _count++;
        _feedback = '对！下轮 $_count 个';
      } else {
        // 先记住实际数量再降档，否则提示里「实际是 X 个」会显示成降档后的数字。
        final int actual = _count;
        if (_count > _minCount) _count--;
        _feedback = _count < actual
            ? '实际是 $actual 个，下轮降到 $_count 个'
            : '实际是 $actual 个，已在最低档保持';
      }
      _asking = false;
    });

    if (_round >= _rounds) {
      _finish();
      return;
    }
    _timer = Timer(const Duration(milliseconds: 600), () {
      if (mounted) _startRound();
    });
  }

  Future<void> _finish() async {
    _timer?.cancel();
    final double accuracy = _correct / _rounds * 100;
    await submitTrainingResult(
      context,
      exerciseId: 'holistic',
      score: accuracy,
      durationSec: _rounds * 2,
      title: '整体感知完成',
      scoreText: '${accuracy.round()} %',
      details: <String>[
        '判断正确 $_correct / $_rounds 次',
        '结束时档位：$_count 个图形',
        '不要逐个数，凭第一眼看出的整体印象回答',
      ],
      onRetry: () {
        _reset();
        _startRound();
      },
    );
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _round = 0;
      _correct = 0;
      _count = 4;
      _cells = null;
      _types = null;
      _showing = false;
      _asking = false;
      _options = null;
      _feedback = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('整体感知')),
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
                icon: Icons.grid_view_rounded,
                color: AppTheme.holistic,
                title: '目标：一眼看一个面，不逐个数',
                description:
                    '一组图形只闪现 0.3 秒，凭整体印象回答数量。答对数量逐步增加，从 4 个一路练到 14 个，练的是"眼脑直映"的底子。',
              ),
              SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '凭第一眼判断数量',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.holistic,
                    ),
                  ),
                  Text(
                    '${_round + (_asking || _showing ? 0 : 1)} / $_rounds 轮',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Expanded(
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    // 方格锁定为正方形且取可用宽高的较小值，保证 4×4 全部可见；
                    // 不再用 childAspectRatio 让格子按宽度撑高导致底部行被裁。
                    final double side = holisticGridSide(
                      Size(constraints.maxWidth, constraints.maxHeight),
                    );
                    final double iconSize = holisticIconSize(side);
                    return Center(
                      child: Container(
                        width: side,
                        height: side,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: GridView.count(
                          crossAxisCount: _gridSize,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1,
                          physics: const NeverScrollableScrollPhysics(),
                          children: List<Widget>.generate(
                            _gridSize * _gridSize,
                            (int cell) {
                              final int? idx = _showing && _cells != null
                                  ? _cells!.indexOf(cell)
                                  : null;
                              final bool hasShape = idx != null && idx >= 0;
                              // 深色主题下深紫对比不足，提亮一档保证看得清。
                              final Color shapeColor = AppTheme.darkMode
                                  ? const Color(0xFFC4B5FD)
                                  : AppTheme.holistic;
                              return Center(
                                child: hasShape
                                    ? Icon(
                                        _icons[_types![idx]],
                                        size: iconSize,
                                        color: shapeColor,
                                      )
                                    : null,
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 16),
              if (_asking && _options != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      '刚才闪现了几个图形？',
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
                      children: _options!.map<Widget>((int option) {
                        return Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: SizedBox(
                            width: 60,
                            height: 52,
                            child: OutlinedButton(
                              onPressed: () => _answer(option),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: AppTheme.holistic,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                '$option',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.holistic,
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
                  fontWeight: FontWeight.w600,
                  color: AppTheme.holistic,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _round / _rounds,
                  minHeight: 8,
                  backgroundColor: AppTheme.divider,
                  color: AppTheme.holistic,
                ),
              ),
              SizedBox(height: 16),
              if (!_showing && !_asking)
                ActionButton(
                  label: _round > 0 ? '继续' : '开始训练',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.holistic,
                  onPressed: _startRound,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
