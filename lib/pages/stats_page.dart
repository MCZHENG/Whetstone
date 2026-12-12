import 'dart:math';

import 'package:flutter/material.dart';

import '../data/exercises.dart';
import '../models/exercise.dart';
import '../storage/result_store.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';

/// 成长统计（M-10）：近 30 天成绩折线 + 6 类表现 + 累计数据。
/// 折线图用 CustomPainter 手绘，零第三方依赖。
class StatsPage extends StatefulWidget {
  StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  int _totalSessions = 0;
  int _totalDuration = 0;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final List<String> ids = trainingCategories
        .expand((TrainingCategory c) => c.exercises)
        .map((Exercise e) => e.id)
        .toList();
    final int total = await ResultStore.instance.totalSessions;
    final int duration = await ResultStore.instance.totalDurationSec;

    // 逐项取历史，标注 id 供折线/类别统计使用。
    final List<LabeledRecord> labeled = <LabeledRecord>[];
    for (final String id in ids) {
      final List<ScoreRecord> history = await ResultStore.instance.historyOf(id);
      for (final ScoreRecord record in history) {
        labeled.add(LabeledRecord(id, record));
      }
    }
    labeled.sort((LabeledRecord a, LabeledRecord b) =>
        b.record.at.compareTo(a.record.at));

    // 默认选记录最多的练习。
    final Map<String, int> perId = <String, int>{};
    for (final LabeledRecord item in labeled) {
      perId[item.id] = (perId[item.id] ?? 0) + 1;
    }
    final String? top = perId.isEmpty
        ? null
        : perId.entries.reduce((MapEntry<String, int> a, MapEntry<String, int> b) =>
            a.value >= b.value ? a : b).key;

    if (!mounted) return;
    setState(() {
      _labeled
        ..clear()
        ..addAll(labeled);
      _totalSessions = total;
      _totalDuration = duration;
      _selectedId = top;
    });
  }

  /// 当前选中练习的近 30 天记录（从旧到新，便于画折线）。
  List<ScoreRecord> get _selectedRecords {
    final String? id = _selectedId;
    if (id == null) return <ScoreRecord>[];
    final DateTime cutoff = DateTime.now().subtract(const Duration(days: 30));
    return _labeled
        .where((LabeledRecord r) => r.id == id && r.record.at.isAfter(cutoff))
        .map((LabeledRecord r) => r.record)
        .toList()
      ..sort((ScoreRecord a, ScoreRecord b) => a.at.compareTo(b.at));
  }

  final List<LabeledRecord> _labeled = <LabeledRecord>[];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('成长统计')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            Responsive.horizontalPadding(context),
            12,
            Responsive.horizontalPadding(context),
            28,
          ),
          child: Responsive.wrap(
            context,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildSummary(),
                SizedBox(height: 20),
                _buildTrendCard(),
                SizedBox(height: 20),
                _buildCategoryCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummary() {
    return Row(
      children: <Widget>[
        Expanded(
          child: _summaryTile('累计训练', '$_totalSessions 次', Icons.fitness_center_rounded),
        ),
        SizedBox(width: 12),
        Expanded(
          child: _summaryTile(
            '累计时长',
            _totalDuration >= 60
                ? '${(_totalDuration / 60).toStringAsFixed(1)} 分'
                : '$_totalDuration 秒',
            Icons.timer_rounded,
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: _summaryTile(
            '有记录项目',
            '${_labeled.map((LabeledRecord r) => r.id).toSet().length} 项',
            Icons.insights_rounded,
          ),
        ),
      ],
    );
  }

  Widget _summaryTile(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: AppTheme.primary),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendCard() {
    final List<Exercise> practiced = trainingCategories
        .expand((TrainingCategory c) => c.exercises)
        .where((Exercise e) => _labeled.any((LabeledRecord r) => r.id == e.id))
        .toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '近 30 天成绩趋势',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          SizedBox(height: 12),
          if (practiced.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  '还没有成绩记录，先去练一项吧',
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
              ),
            )
          else ...<Widget>[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: practiced.map<Widget>((Exercise e) {
                  final bool selected = e.id == _selectedId;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(e.title),
                      selected: selected,
                      onSelected: (_) =>
                          setState(() => _selectedId = e.id),
                      selectedColor: AppTheme.tint(e.color),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        color: selected ? e.color : AppTheme.textSecondary,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            SizedBox(height: 18),
            SizedBox(
              height: 180,
              child: _TrendChart(
                records: _selectedRecords,
                color: findExercise(_selectedId ?? '')?.color ?? AppTheme.primary,
              ),
            ),
            SizedBox(height: 10),
            _buildComparison(),
          ],
        ],
      ),
    );
  }

  Widget _buildComparison() {
    final List<ScoreRecord> records = _selectedRecords;
    if (records.length < 2) {
      return Text(
        '再练几次就能看到趋势对比',
        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
      );
    }
    final DateTime weekAgo = DateTime.now().subtract(const Duration(days: 7));
    final List<ScoreRecord> recent =
        records.where((ScoreRecord r) => r.at.isAfter(weekAgo)).toList();
    final List<ScoreRecord> older =
        records.where((ScoreRecord r) => !r.at.isAfter(weekAgo)).toList();
    if (recent.isEmpty || older.isEmpty) {
      return Text(
        '最近 7 天与之前各需至少 1 次记录才能对比',
        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
      );
    }
    double avg(List<ScoreRecord> list) =>
        list.map((ScoreRecord r) => r.score).reduce((double a, double b) => a + b) /
        list.length;
    final double delta = avg(recent) - avg(older);
    final Exercise? exercise = findExercise(_selectedId ?? '');
    return Text(
      '较上周 ${delta >= 0 ? '+' : ''}${exercise?.formatScore(delta) ?? delta.toStringAsFixed(1)}（近 ${recent.length} 次 vs 前 ${older.length} 次）',
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: delta >= 0 ? AppTheme.primary : AppTheme.reaction,
      ),
    );
  }

  Widget _buildCategoryCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '各类训练活跃度',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          SizedBox(height: 4),
          Text(
            '按最近 30 天训练次数统计',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
          SizedBox(height: 16),
          ...trainingCategories.map<Widget>((TrainingCategory c) {
            final int count = _labeled
                .where((LabeledRecord r) =>
                    c.exercises.any((Exercise e) => e.id == r.id))
                .length;
            final int maxCount = _labeled.isEmpty
                ? 1
                : trainingCategories
                    .map((TrainingCategory cat) => _labeled
                        .where((LabeledRecord r) =>
                            cat.exercises.any((Exercise e) => e.id == r.id))
                        .length)
                    .reduce((int a, int b) => a > b ? a : b);
            final double ratio = maxCount == 0 ? 0 : count / maxCount;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 78,
                    child: Text(
                      c.title.replaceAll('训练', ''),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 10,
                        backgroundColor: AppTheme.divider,
                        color: c.color,
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  SizedBox(
                    width: 28,
                    child: Text(
                      '$count',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}

/// 带练习 id 的历史记录（页面内标注）。
class LabeledRecord {
  LabeledRecord(this.id, this.record);

  final String id;
  final ScoreRecord record;
}

/// 简易折线图：近 30 天成绩，零依赖 CustomPainter。
class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.records, required this.color});

  final List<ScoreRecord> records;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (records.length < 2) {
      return Center(
        child: Text(
          '至少 2 次记录才能画趋势',
          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
      );
    }
    return CustomPaint(
      painter: _LinePainter(
        values: records.map((ScoreRecord r) => r.score).toList(),
        color: color,
      ),
      size: Size(double.infinity, 180),
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double minV = values.reduce(min);
    final double maxV = values.reduce(max);
    final double span = (maxV - minV).abs() < 0.01 ? 1 : maxV - minV;
    final double pad = 18;
    final double w = size.width - pad * 2;
    final double h = size.height - pad * 2;

    // 网格线
    final Paint grid = Paint()
      ..color = AppTheme.divider
      ..strokeWidth = 1;
    for (int i = 0; i <= 3; i++) {
      final double y = pad + h * i / 3;
      canvas.drawLine(Offset(pad, y), Offset(pad + w, y), grid);
    }

    final List<Offset> points = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final double x = pad + (values.length == 1 ? 0 : w * i / (values.length - 1));
      final double y = pad + h - ((values[i] - minV) / span) * h;
      points.add(Offset(x, y));
    }

    final Paint line = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Path path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, line);

    for (final Offset p in points) {
      canvas.drawCircle(p, 4, Paint()..color = color);
      canvas.drawCircle(
        p,
        4,
        Paint()
          ..color = AppTheme.surface
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}
