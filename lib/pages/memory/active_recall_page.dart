import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 主动回忆：先记 8 个词，时间到合上自由回忆，输入还能想起的全部。
/// 测试效应——考一遍比看五遍记得牢。
class ActiveRecallPage extends StatefulWidget {
  ActiveRecallPage({super.key});

  @override
  State<ActiveRecallPage> createState() => _ActiveRecallPageState();
}

List<String> _wordPool = <String>[
  '苹果', '火车', '眼镜', '河流', '钢琴', '云朵', '书包', '雨伞',
  '镜子', '蜡烛', '山坡', '钟表', '灯塔', '绵羊', '铅笔', '沙发',
  '风筝', '邮箱', '月亮', '草帽', '铁塔', '糖果', '蜜蜂', '报纸',
  '雪山', '铃铛', '橘子', '窗帘', '石桥', '竹林', '铜锣', '香蕉',
  '地图', '茶壶', '帆船', '星星', '水井', '镰刀', '皮球', '灯笼',
];

enum _Phase { idle, studying, recalling }

class _ActiveRecallPageState extends State<ActiveRecallPage> {
  final Random _random = Random();
  final TextEditingController _controller = TextEditingController();
  Timer? _timer;

  _Phase _phase = _Phase.idle;
  List<String> _targets = <String>[];
  int _secondsLeft = 30;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _start() {
    final List<String> pool = List<String>.of(_wordPool)..shuffle(_random);
    setState(() {
      _targets = pool.take(8).toList();
      _phase = _Phase.studying;
      _secondsLeft = 30;
    });
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), (Timer t) {
      if (!mounted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) _toRecall();
    });
  }

  void _toRecall() {
    _timer?.cancel();
    _controller.clear();
    setState(() => _phase = _Phase.recalling);
  }

  Future<void> _submit() async {
    final String raw = _controller.text.trim();
    if (raw.isEmpty) return;
    final List<String> answered = raw
        .split(RegExp(r'[\s,，、;；]+'))
        .map((String w) => w.trim())
        .where((String w) => w.isNotEmpty)
        .toList();
    final Set<String> hit = answered
        .where((String w) => _targets.contains(w))
        .toSet();
    final List<String> missed =
        _targets.where((String w) => !hit.contains(w)).toList();

    await submitTrainingResult(
      context,
      exerciseId: 'active_recall',
      score: hit.length.toDouble(),
      // 命中词数是成绩，8 个总词数给出独立召回率维度。
      accuracy: hit.length / 8 * 100,
      // 记忆阶段实际用时（30 秒倒计时）+ 回忆输入约 15 秒。
      durationSec: (30 - _secondsLeft) + 15,
      title: '主动回忆完成',
      scoreText: '${hit.length} / 8 个',
      details: <String>[
        '写出了 ${answered.length} 个词，命中 ${hit.length} 个',
        if (missed.isNotEmpty) '漏掉：${missed.join('、')}',
        '答不出的地方先空想 30 秒再看，错处最难忘',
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
      _targets = <String>[];
      _secondsLeft = 30;
    });
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('主动回忆')),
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
                icon: Icons.quiz_rounded,
                color: AppTheme.recall,
                title: '看得顺 ≠ 记得住，考一遍才算数',
                description:
                    '重读只是「眼熟错觉」。合上书把答案说出来，大脑被迫检索，记忆痕迹才被强化。答不出的先空想 30 秒再看。',
              ),
              SizedBox(height: 18),
              if (_phase == _Phase.idle)
                _buildIdle()
              else if (_phase == _Phase.studying)
                _buildStudy()
              else
                _buildRecall(),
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
                '8 个词 · 30 秒记忆 · 自由回忆',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '记的时候别机械重复，试着把词串成一个小故事——回想时会容易得多。',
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
            backgroundColor: AppTheme.recall,
            foregroundColor: Colors.white,
            minimumSize: Size(0, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: Icon(Icons.play_arrow_rounded),
          label: Text('开始记忆'),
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
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.recall,
                ),
              ),
              SizedBox(height: 6),
              Text(
                '记住这些词，时间到就合上',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: _targets.map<Widget>((String w) {
                  return Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.tint(AppTheme.recall),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      w,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.recall,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _toRecall,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.recall,
            foregroundColor: Colors.white,
            minimumSize: Size(0, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: Icon(Icons.visibility_off_rounded),
          label: Text('合上，开始回忆'),
        ),
      ],
    );
  }

  Widget _buildRecall() {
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
                '自由回忆',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '把还能想起的词写下来，用空格或逗号分开。想不起来的先空想一会儿，别急着放弃。',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 14),
        TextField(
          controller: _controller,
          maxLines: 3,
          autofocus: true,
          decoration: InputDecoration(
            hintText: '例如：苹果 钟表 帆船……',
            filled: true,
            fillColor: AppTheme.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppTheme.divider),
            ),
          ),
        ),
        SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.recall,
            foregroundColor: Colors.white,
            minimumSize: Size(0, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: Icon(Icons.check_rounded),
          label: Text('提交，核对成绩'),
        ),
      ],
    );
  }
}
