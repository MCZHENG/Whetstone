import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../services/adaptive_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// N-back：判断当前刺激是否与前面第 N 个相同。
/// M-15：双模态——数字（言语）与位置（3×3 格子高亮），零音频依赖。
enum _Modality { number, position }

class NbackPage extends StatefulWidget {
  NbackPage({super.key});

  @override
  State<NbackPage> createState() => _NbackPageState();
}

class _NbackPageState extends State<NbackPage> {
  static int _sequenceLength = 20;

  final Random _random = Random();
  Timer? _timer;

  static const int _maxN = 4; // 自适应上限：4-back
  int _n = 1;
  _Modality _modality = _Modality.number; // 数字 / 位置双模态
  String _adaptiveHint = '连续 3 次 ≥80% 自动升档 · 连续 2 次 <60% 降档';
  late List<int> _sequence;
  int _index = -1;
  int _hits = 0;
  int _misses = 0;
  int _falseAlarms = 0;
  int _correctRejections = 0;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _loadAdaptive();
  }

  Future<void> _loadAdaptive() async {
    final int level = await AdaptiveService.loadLevel(
      'nback',
      minLevel: 1,
      maxLevel: _maxN,
    );
    if (!mounted) return;
    setState(() {
      _n = level;
      _generateSequence();
    });
  }

  void _generateSequence() {
    // 数字模态：1~9；位置模态：0~8 的格子索引。
    _sequence = List<int>.generate(
      _sequenceLength,
      (_) => _modality == _Modality.number
          ? _random.nextInt(9) + 1
          : _random.nextInt(9),
    );
    // 保证有若干个命中项，让训练有意义。
    for (int i = _n + 2; i < _sequenceLength; i += 4) {
      _sequence[i] = _sequence[i - _n];
    }
  }

  void _setModality(_Modality m) {
    if (_running) return;
    setState(() => _modality = m);
    _generateSequence();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    _generateSequence();
    _index = -1;
    _hits = 0;
    _misses = 0;
    _falseAlarms = 0;
    _correctRejections = 0;
    _running = true;
    setState(() {});
    _advance();
  }

  void _advance() {
    _index++;
    if (_index >= _sequenceLength) {
      _finish();
      return;
    }
    setState(() {});
    _timer = Timer(Duration(milliseconds: 1800), () {
      if (mounted) _advance();
    });
  }

  bool get _isMatch {
    if (_index < _n) return false;
    return _sequence[_index] == _sequence[_index - _n];
  }

  void _answer(bool saysSame) {
    if (!_running || _index < 0 || _index >= _sequenceLength) return;
    _timer?.cancel();
    final bool actual = _isMatch;
    setState(() {
      if (actual && saysSame) _hits++;
      if (actual && !saysSame) _misses++;
      if (!actual && saysSame) _falseAlarms++;
      if (!actual && !saysSame) _correctRejections++;
    });
    _advance();
  }

  Future<void> _finish() async {
    _timer?.cancel();
    _running = false;
    final int answered = _hits + _misses + _falseAlarms + _correctRejections;
    final double accuracy = answered == 0
        ? 0
        : (_hits + _correctRejections) / answered * 100;

    // 自适应判定：≥80% 好，<60% 吃力，中间区间中性不累计。
    final AdaptiveOutcome outcome = await AdaptiveService.record(
      'nback',
      good: accuracy >= 80 ? true : (accuracy < 60 ? false : null),
      minLevel: 1,
      maxLevel: _maxN,
    );
    setState(() {
      if (outcome.promoted || outcome.demoted) {
        _n = outcome.level;
        _generateSequence();
      }
      _adaptiveHint = outcome.hint;
    });

    await submitTrainingResult(
      context,
      exerciseId: 'nback',
      score: accuracy,
      accuracy: accuracy,
      // 20 个刺激 × 1.8 秒/刺激（与 _advance 的 Timer 一致）。
      durationSec: (_sequenceLength * 1.8).round(),
      title: 'N-back 完成',
      scoreText: '${accuracy.round()} %',
      details: <String>[
        '$_n-back · ${_modality == _Modality.number ? "数字模态" : "位置模态"} · 共 $_sequenceLength 个刺激',
        '命中 $_hits · 漏 $_misses · 误 $_falseAlarms · 正确拒绝 $_correctRejections',
        outcome.promoted
            ? '自适应：已自动升到第 ${outcome.level}-back'
            : outcome.hint,
      ],
      onRetry: _start,
    );
  }

  /// 位置模态：3×3 格子中当前索引高亮。
  Widget _buildPositionGrid(int active) {
    return SizedBox(
      width: Responsive.scale(context, 170).clamp(170.0, 200.0),
      height: Responsive.scale(context, 170).clamp(170.0, 200.0),
      child: GridView.count(
        crossAxisCount: 3,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        children: List<Widget>.generate(9, (int i) {
          final bool on = i == active;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            decoration: BoxDecoration(
              color: on ? AppTheme.nback : AppTheme.divider.withOpacity(0.4),
              borderRadius: BorderRadius.circular(12),
            ),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('N-back')),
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
                icon: Icons.repeat_rounded,
                color: AppTheme.nback,
                title: '当前刺激和前面第 N 个一样吗？',
                description:
                    '数字模态看数字，位置模态看 3×3 格子里高亮的位置。同时练保持、更新与抑制。一轮 20 个刺激，每个约 1.8 秒。',
              ),
              SizedBox(height: 16),
              LevelSelector(
                labels: <String>['数字模态', '位置模态'],
                selected: _modality.index,
                color: AppTheme.nback,
                onChanged: (int i) => _setModality(_Modality.values[i]),
              ),
              SizedBox(height: 12),
              LevelSelector(
                labels: List<String>.generate(
                  _maxN,
                  (int i) => '${i + 1}-back',
                ),
                selected: _n - 1,
                color: AppTheme.nback,
                onChanged: (int i) {
                  if (_running) return;
                  setState(() => _n = i + 1);
                  AdaptiveService.setLevel('nback', _n);
                  _generateSequence();
                },
              ),
              SizedBox(height: 8),
              Text(
                _adaptiveHint,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 20),
              Container(
                height: 200,
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                alignment: Alignment.center,
                child: _running && _index >= 0
                    ? (_modality == _Modality.number
                        ? Text(
                            '${_sequence[_index]}',
                            style: TextStyle(
                              fontSize: 80,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.nback,
                            ),
                          )
                        : _buildPositionGrid(_sequence[_index]))
                    : Text(
                        '点「开始」进入训练',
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
                  Text(
                    _running ? '${_index + 1} / $_sequenceLength' : '就绪',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  Text(
                    '命中 $_hits · 误 $_falseAlarms',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              Spacer(),
              Row(
                children: <Widget>[
                  Expanded(
                    child: AnswerButton(
                      label: '相同',
                      kind: AnswerKind.positive,
                      icon: Icons.check_rounded,
                      onPressed: () => _answer(true),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: AnswerButton(
                      label: '不同',
                      kind: AnswerKind.negative,
                      icon: Icons.close_rounded,
                      onPressed: () => _answer(false),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14),
              if (!_running)
                ActionButton(
                  label: '开始一轮',
                  icon: Icons.play_arrow_rounded,
                  color: AppTheme.nback,
                  onPressed: _start,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
