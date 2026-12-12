import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 一组意群成块的练习材料：分块后的文本 + 核对要点。
class _ChunkItem {
  _ChunkItem(this.chunks, this.gist);

  final List<String> chunks;
  final String gist;
}

/// 视幅扩大：看分块文本，练一眼抓一整块。
class SpanExpandPage extends StatefulWidget {
  SpanExpandPage({super.key});

  @override
  State<SpanExpandPage> createState() => _SpanExpandPageState();
}

class _SpanExpandPageState extends State<SpanExpandPage> {
  static List<_ChunkItem> _items = <_ChunkItem>[
    _ChunkItem(<String>['先看目录', '再提问题', '带着目的读'], '先问后读，读前先花一分钟定目的'),
    _ChunkItem(<String>['眼睛不回头', '一行读一遍', '卡住也往前'], '笔尖引导锁住视线，消灭回读'),
    _ChunkItem(<String>['一眼一块', '每行三四次', '之字形下移'], '把词连成 4–5 词的意群，一眼抓一整块'),
    _ChunkItem(<String>['读窄栏文本', '练外围视野', '头两周不习惯'], '窄栏训练扩视幅最快'),
    _ChunkItem(<String>['先略读抓主旨', '再扫读找关键词', '只精读难点'], '略读扫读定位，精读只攻难点'),
  ];

  int _index = 0;
  bool _revealed = false;
  int _correct = 0;
  int _wrong = 0;

  void _show() {
    setState(() {
      _revealed = true;
      _correct++;
    });
  }

  void _next() {
    if (_index + 1 >= _items.length) {
      _finish();
      return;
    }
    setState(() {
      _index++;
      _revealed = false;
    });
  }

  void _skip() {
    setState(() {
      _wrong++;
      _revealed = true;
    });
  }

  Future<void> _finish() async {
    final double score = _correct.toDouble();
    await submitTrainingResult(
      context,
      exerciseId: 'span_expand',
      score: score,
      accuracy: _correct / _items.length * 100,
      durationSec: _items.length * 5,
      title: '视幅扩大完成',
      scoreText: '$_correct 题',
      details: <String>[
        '读出要点 $_correct 题，跳过 $_wrong 题',
        '共 ${_items.length} 组意群',
        '目标是每行落点 3–4 次，不再逐字爬',
      ],
      onRetry: _reset,
    );
  }

  void _reset() {
    setState(() {
      _index = 0;
      _correct = 0;
      _wrong = 0;
      _revealed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final _ChunkItem item = _items[_index];
    return Scaffold(
      appBar: AppBar(title: Text('视幅扩大')),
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
                icon: Icons.view_week_rounded,
                color: AppTheme.chunk,
                title: '目标：一眼一块，不再逐字爬',
                description:
                    '视线落在词组中心，试着一眼抓一整块，再核对是否读对。每行只落 3–4 次。',
              ),
              SizedBox(height: 20),
              Text(
                '第 ${_index + 1} / ${_items.length} 组',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 10),
              Container(
                padding: EdgeInsets.symmetric(vertical: 34, horizontal: 16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 14,
                  children: item.chunks.map<Widget>((String chunk) {
                    return Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.tint(AppTheme.chunk),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        chunk,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.chunk,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              SizedBox(height: 16),
              if (_revealed)
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.tint(AppTheme.primary),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '要点：${item.gist}',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              Spacer(),
              Text(
                '读出 $_correct 题 · 跳过 $_wrong 题',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 12),
              if (!_revealed)
                ActionButton(
                  label: '我读出来了',
                  icon: Icons.check_circle_rounded,
                  color: AppTheme.chunk,
                  onPressed: _show,
                )
              else
                ActionButton(
                  label: _index + 1 >= _items.length ? '查看结果' : '下一组',
                  icon: Icons.arrow_forward_rounded,
                  color: AppTheme.chunk,
                  onPressed: _next,
                ),
              if (!_revealed)
                TextButton(onPressed: _skip, child: Text('没读出来，跳过')),
            ],
          ),
        ),
      ),
    );
  }
}
