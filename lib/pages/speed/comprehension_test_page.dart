import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/passages.dart';
import '../../services/level_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';
import 'guided_reader.dart';

/// 水平测试：以当前级别速度读完一篇短文，回答 4 道理解题。
/// 成绩 = 阅读速度 × 理解率；理解率 ≥60% 计为有效成绩，累计 3 次自动升一级。
class ComprehensionTestPage extends StatefulWidget {
  ComprehensionTestPage({super.key});

  @override
  State<ComprehensionTestPage> createState() => _ComprehensionTestPageState();
}

enum _Phase { idle, reading, quiz }

class _ComprehensionTestPageState extends State<ComprehensionTestPage> {
  final Random _random = Random();
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _timer;

  _Phase _phase = _Phase.idle;
  bool _paused = false;
  int _level = 1;
  int _passCount = 0; // 当前级别已累计的有效测试次数

  Passage _passage = kPassages.first;
  List<String> _blocks = <String>[];
  int _index = 0;

  int _qIndex = 0;
  int _correct = 0;
  int? _picked; // 当前题已选项
  String _feedback = '';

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
    _passCount = await SpeedLevelService.loadPassCount();
    if (mounted) setState(() {});
  }

  int get _cpm => SpeedLevelService.cpmOf(_level);
  int get _blockLen => SpeedLevelService.blockLenOf(_level);
  int get _blockMs => (_blockLen * 60000 / _cpm).round();

  void _startReading() {
    _passage = pickPassage(_random);
    _blocks = splitBlocks(_passage.text, _blockLen);
    _index = 0;
    _qIndex = 0;
    _correct = 0;
    _picked = null;
    _feedback = '';
    _paused = false;
    setState(() => _phase = _Phase.reading);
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
    if (_paused) {
      _scheduleNext(); // 暂停期间不翻页，保持原节奏等待恢复
      return;
    }
    if (_index < _blocks.length - 1) {
      setState(() => _index++);
      _scheduleNext();
    } else {
      _timer?.cancel();
      _stopwatch.stop();
      setState(() => _phase = _Phase.quiz);
    }
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _stopwatch.stop();
    } else {
      _stopwatch.start();
    }
  }

  /// 提前结束阅读，直接进入答题，保证仍按真实作答结算。
  void _finishReading() {
    _timer?.cancel();
    _stopwatch.stop();
    setState(() {
      _paused = false;
      _phase = _Phase.quiz;
    });
  }

  Future<void> _answer(int picked) async {
    if (_picked != null) return; // 本题已作答
    final PassageQuestion q = _passage.questions[_qIndex];
    final bool correct = picked == q.answer;
    setState(() {
      _picked = picked;
      if (correct) _correct++;
      _feedback = correct ? '答对了' : '正确答案：${q.options[q.answer]}';
    });

    _timer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      if (_qIndex < _passage.questions.length - 1) {
        setState(() {
          _qIndex++;
          _picked = null;
          _feedback = '';
        });
      } else {
        _submit();
      }
    });
  }

  Future<void> _submit() async {
    final double seconds = _stopwatch.elapsedMilliseconds / 1000;
    if (seconds < 0.5) return;
    final double wpm = _passage.charCount / seconds * 60;
    final int comp = (_correct / _passage.questions.length * 100).round();
    final bool valid = comp >= 60;
    final double effective = wpm * comp / 100;

    // 理解率达标才计入升级进度
    SpeedLevelResult res =
        SpeedLevelResult(level: _level, promoted: false);
    if (valid) {
      res = await SpeedLevelService.recordValidTest();
      _passCount = await SpeedLevelService.loadPassCount();
      _level = res.level;
    }

    final List<String> details = <String>[
      '《${_passage.title}》${_passage.charCount} 字 · 用时 ${seconds.toStringAsFixed(0)} 秒',
      '阅读速度 ${wpm.round()} 字/分 · 理解率 $comp%',
      if (valid && res.promoted)
        '理解率达标 · 级别提升至 L${res.level}（${SpeedLevelService.cpmOf(res.level)} 字/分）'
      else if (valid)
        '有效成绩：当前级别累计 $_passCount / 3 次'
      else
        '理解率不足 60%，本次不计入升级进度',
    ];

    if (!mounted) return;
    await submitTrainingResult(
      context,
      exerciseId: 'level_test',
      score: effective,
      accuracy: comp.toDouble(),
      durationSec: seconds.round(),
      title: '水平测试完成',
      scoreText: '${effective.round()} 字/分',
      details: details,
      onRetry: () {
        _loadLevel();
        setState(() => _phase = _Phase.idle);
      },
    );
  }

  Future<void> _loadLevel() async {
    _level = await SpeedLevelService.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('水平测试')),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            Responsive.horizontalPadding(context),
            8,
            Responsive.horizontalPadding(context),
            28,
          ),
          child: _phase == _Phase.quiz
              ? _buildQuiz()
              : _buildReading(),
        ),
      ),
    );
  }

  // —— 阅读阶段（含待开始态） ——

  Widget _buildReading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TrainingIntro(
          icon: Icons.fact_check_rounded,
          color: AppTheme.levelTest,
          title: '目标：速度与理解一起达标',
          description:
              '以当前级别速度读完短文，随后回答 4 道理解题。理解率 ≥60% 计为有效成绩，当前级别累计 3 次有效自动升一级。',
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
                color: AppTheme.levelTest,
              ),
            ),
            Text(
              _phase == _Phase.reading
                  ? '${_index + 1} / ${_blocks.length} 块'
                  : '有效进度 $_passCount / 3',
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
            child: _phase == _Phase.reading
                ? SingleChildScrollView(
                    child: BlockHighlightText(
                      blocks: _blocks,
                      current: _index,
                      color: AppTheme.levelTest,
                    ),
                  )
                : Center(
                    child: Text(
                      '《${_passage.title}》\n共 ${_passage.charCount} 字\n\n点下方按钮开始，读完直接进入答题',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.8,
                        color: AppTheme.textSecondary,
                      ),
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
            color: AppTheme.levelTest,
          ),
        ),
        SizedBox(height: 16),
        if (_phase == _Phase.idle)
          ActionButton(
            label: '开始测试',
            icon: Icons.play_arrow_rounded,
            color: AppTheme.levelTest,
            onPressed: _startReading,
          ),
        if (_phase == _Phase.reading)
          TrainingControls(
            paused: _paused,
            color: AppTheme.levelTest,
            onTogglePause: _togglePause,
            onStop: _finishReading,
            stopLabel: '结束阅读，去答题',
          ),
      ],
    );
  }

  // —— 答题阶段 ——

  Widget _buildQuiz() {
    final PassageQuestion q = _passage.questions[_qIndex];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              '理解题 ${_qIndex + 1} / ${_passage.questions.length}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.levelTest,
              ),
            ),
            Text(
              '已答对 $_correct 题',
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        SizedBox(height: 18),
        Container(
          padding: EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '《${_passage.title}》',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 8),
              Text(
                q.question,
                style: TextStyle(
                  fontSize: 17,
                  height: 1.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 16),
        ...List<Widget>.generate(q.options.length, (int i) {
          final bool isPicked = _picked == i;
          final bool isAnswer = q.answer == i;
          Color borderColor = AppTheme.divider;
          Color textColor = AppTheme.textPrimary;
          if (_picked != null) {
            if (isAnswer) {
              borderColor = AppTheme.levelTest;
              textColor = AppTheme.levelTest;
            } else if (isPicked) {
              borderColor = AppTheme.textSecondary;
              textColor = AppTheme.textSecondary;
            }
          }
          return Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: OutlinedButton(
              onPressed: _picked == null ? () => _answer(i) : null,
              style: OutlinedButton.styleFrom(
                minimumSize: Size(0, 52),
                side: BorderSide(color: borderColor, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.centerLeft,
              ),
              child: Text(
                q.options[i],
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
          );
        }),
        SizedBox(height: 8),
        Text(
          _feedback,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.levelTest,
          ),
        ),
      ],
    );
  }
}
