import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 6×6 搜索网格的边长：取可用宽高较小值锁定正方形，保证 36 格全部落在
/// 可视区内。与整体感知同源——若让 GridView 按宽度撑高，矮屏/横屏时
/// 底部行会被裁，目标可能藏在视野外。
double visualSearchGridSide(Size available) =>
    min(available.width, available.height);

/// 视觉搜索：在干扰字符里快速锁定并点掉目标数字。
class VisualSearchPage extends StatefulWidget {
  VisualSearchPage({super.key});

  @override
  State<VisualSearchPage> createState() => _VisualSearchPageState();
}

class _VisualSearchPageState extends State<VisualSearchPage> {
  // 目标候选：数字 0-9 + 大写字母（剔除与 1、0 形近的 I、O）。
  static const List<String> _candidates = <String>[
    '0', '1', '2', '3', '4', '5', '6', '7', '8', '9',
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'J', 'K',
    'L', 'M', 'N', 'P', 'Q', 'R', 'S', 'T', 'U', 'V',
    'W', 'X', 'Y', 'Z',
  ];
  static int _targetCount = 6;

  final Random _random = Random();
  final List<String> _cells = List<String>.filled(36, '0');
  final Set<int> _targetIndexes = <int>{};
  // 每局随机换目标（数字或字母），不再固定为 9。
  String _target = '9';

  Stopwatch? _stopwatch;
  Timer? _ticker;
  Duration _elapsed = Duration.zero;
  int _found = 0;
  bool _running = false;
  bool _paused = false;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _newBoard() {
    _ticker?.cancel();
    // 每局随机选一个目标字符（数字或字母）。
    _target = _candidates[_random.nextInt(_candidates.length)];
    // 干扰池 = 除目标外的全部候选，保证干扰格里永远不会出现目标字符。
    final List<String> pool =
        _candidates.where((String c) => c != _target).toList();
    for (int i = 0; i < _cells.length; i++) {
      _cells[i] = pool[_random.nextInt(pool.length)];
    }
    _targetIndexes.clear();
    final List<int> all = List<int>.generate(36, (int i) => i)..shuffle();
    _targetIndexes.addAll(all.take(_targetCount));
    // 关键修复：把目标字符真正写进目标格。
    // 原实现棋盘里从不包含目标字符，用户根本找不到目标。
    for (final int idx in _targetIndexes) {
      _cells[idx] = _target;
    }

    setState(() {
      _found = 0;
      _elapsed = Duration.zero;
      _running = false;
      _paused = false;
    });
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _stopwatch?.stop();
    } else {
      _stopwatch?.start();
    }
  }

  void _tap(int index) {
    if (_paused) return;
    if (!_targetIndexes.contains(index)) return;
    if (!_running) {
      _running = true;
      _stopwatch = Stopwatch()..start();
      _ticker = Timer.periodic(Duration(milliseconds: 100), (Timer t) {
        if (_paused) return;
        if (!mounted) return;
        setState(() => _elapsed = _stopwatch!.elapsed);
      });
    }
    setState(() {
      _found++;
      _cells[index] = '✓';
    });
    if (_found >= _targetCount) {
      _finish();
    }
  }

  Future<void> _finish() async {
    _ticker?.cancel();
    _stopwatch?.stop();
    final double seconds = _elapsed.inMilliseconds / 1000.0;
    setState(() {
      _running = false;
      _paused = false;
    });

    await submitTrainingResult(
      context,
      exerciseId: 'visual_search',
      score: seconds,
      title: '视觉搜索完成',
      scoreText: '${seconds.toStringAsFixed(1)} s',
      details: <String>[
        '找出全部 $_targetCount 个 $_target',
        '练的是选择性注意——从噪音里挑出重要的',
        '换一组再练，用时越短越好',
      ],
      onRetry: _newBoard,
      durationSec: _elapsed.inSeconds,
    );
  }

  @override
  void initState() {
    super.initState();
    _newBoard();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('视觉搜索')),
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
                icon: Icons.search_rounded,
                color: AppTheme.search,
                title: '找出全部目标并点掉',
                description:
                    '在干扰字符里快速锁定目标，练选择性注意。找到第一个即开始计时，'
                    '找全目标即结束，用时越短越好。',
              ),
              SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '找出 $_target · 剩余 ${_targetCount - _found} 个',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    '${(_elapsed.inMilliseconds / 1000).toStringAsFixed(1)} s',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.search,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Expanded(
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final double side = visualSearchGridSide(
                      Size(constraints.maxWidth, constraints.maxHeight),
                    );
                    return Center(
                      child: SizedBox(
                        width: side,
                        height: side,
                        child: GridView.count(
                          crossAxisCount: 6,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
                          physics: const NeverScrollableScrollPhysics(),
                          children: List<Widget>.generate(36, (int index) {
                            final bool found = _cells[index] == '✓';
                            return Material(
                              color: found
                                  ? AppTheme.tint(AppTheme.tap)
                                  : AppTheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                onTap: () => _tap(index),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(color: AppTheme.divider),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    _cells[index],
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: found
                                          ? AppTheme.tap
                                          : AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 14),
              if (_running)
                TrainingControls(
                  paused: _paused,
                  color: AppTheme.search,
                  onTogglePause: _togglePause,
                  onStop: _finish,
                )
              else
                ActionButton(
                  label: '换一组',
                  icon: Icons.shuffle_rounded,
                  color: AppTheme.search,
                  onPressed: _newBoard,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
