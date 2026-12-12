import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/passages.dart';
import '../../services/level_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';
import 'guided_reader.dart';

/// 速读实战：真实短文 + 引导块逐块推进。
/// 块长与推进速度由当前速读级别决定；眼睛跟着块走，尽量不默读。
class SpeedPracticePage extends StatefulWidget {
  SpeedPracticePage({super.key});

  @override
  State<SpeedPracticePage> createState() => _SpeedPracticePageState();
}

class _SpeedPracticePageState extends State<SpeedPracticePage> {
  final Random _random = Random();
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _timer;

  int _level = 1;
  Passage _passage = kPassages.first;
  List<String> _blocks = <String>[];
  int _index = 0;
  bool _running = false;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    _level = await SpeedLevelService.load();
    _prepare();
    if (mounted) setState(() {});
  }

  int get _cpm => SpeedLevelService.cpmOf(_level);
  int get _blockLen => SpeedLevelService.blockLenOf(_level);
  int get _blockMs => (_blockLen * 60000 / _cpm).round();

  void _prepare() {
    _passage = pickPassage(_random);
    _blocks = splitBlocks(_passage.text, _blockLen);
    _index = 0;
  }

  void _start() {
    _prepare();
    setState(() {
      _running = true;
      _paused = false;
    });
    _stopwatch
      ..reset()
      ..start();
    _scheduleNext();
  }

  void _scheduleNext() {
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: _blockMs), _advance);
  }

  void _advance() {
    if (!mounted) return;
    if (_index < _blocks.length - 1) {
      setState(() => _index++);
      _scheduleNext();
    } else {
      _finish();
    }
  }

  void _togglePause() {
    if (_paused) {
      _paused = false;
      _stopwatch.start();
      _scheduleNext();
    } else {
      _timer?.cancel();
      _stopwatch.stop();
      _paused = true;
    }
    setState(() {});
  }

  Future<void> _finish() async {
    _timer?.cancel();
    _stopwatch.stop();
    setState(() => _running = false);
    final double seconds = _stopwatch.elapsedMilliseconds / 1000;
    if (seconds < 0.5) return;
    final double wpm = _passage.charCount / seconds * 60;

    await submitTrainingResult(
      context,
      exerciseId: 'speed_practice',
      score: wpm,
      durationSec: seconds.round(),
      title: '速读实战完成',
      scoreText: '${wpm.round()} 字/分',
      details: <String>[
        '《${_passage.title}》共 ${_passage.charCount} 字',
        '用时 ${seconds.toStringAsFixed(0)} 秒 · 目标速度 ${_cpm} 字/分',
        '眼睛跟着引导块走，尽量不默读',
      ],
      onRetry: () {
        _reloadAndPrepare();
        setState(() {});
      },
    );
  }

  /// 结果页「再来一次」：重读级别（测试中可能已升级）并换篇。
  Future<void> _reloadAndPrepare() async {
    _level = await SpeedLevelService.load();
    _prepare();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('速读实战')),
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
                icon: Icons.menu_book_rounded,
                color: AppTheme.speedPractice,
                title: '目标：跟着引导块，成块看字不默读',
                description:
                    '整段短文以引导块逐块推进，块长与速度由当前级别决定。看不清也别倒回去，坚持读完。想测正式成绩请用「水平测试」。',
              ),
              SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '级别 L$_level · ${_cpm} 字/分 · 块长 $_blockLen 字',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.speedPractice,
                    ),
                  ),
                  Text(
                    '${_index + 1} / ${_blocks.length} 块',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Expanded(
                child: Container(
                  padding: EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: SingleChildScrollView(
                    child: BlockHighlightText(
                      blocks: _blocks,
                      current: _running && !_paused ? _index : -1,
                      color: AppTheme.speedPractice,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _blocks.isEmpty
                      ? 0
                      : (_index + 1) / _blocks.length,
                  minHeight: 8,
                  backgroundColor: AppTheme.divider,
                  color: AppTheme.speedPractice,
                ),
              ),
              SizedBox(height: 16),
              if (!_running)
                ActionButton(
                  label: '开始阅读',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.speedPractice,
                  onPressed: _start,
                )
              else
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _togglePause,
                        style: OutlinedButton.styleFrom(
                          minimumSize: Size(0, 52),
                          side: BorderSide(
                            color: AppTheme.speedPractice,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: Icon(
                          _paused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                          color: AppTheme.speedPractice,
                        ),
                        label: Text(
                          _paused ? '继续' : '暂停',
                          style: TextStyle(
                            color: AppTheme.speedPractice,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: ActionButton(
                        label: '结束并结算',
                        icon: Icons.stop_rounded,
                        color: AppTheme.speedPractice,
                        onPressed: _finish,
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
