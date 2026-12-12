import 'package:flutter/material.dart';

import '../data/exercises.dart';
import '../models/exercise.dart';
import '../storage/result_store.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/common.dart';

/// 类别内的练习列表页：接收类别 id，展示该类别下所有练习入口。
class CategoryPage extends StatefulWidget {
  CategoryPage({super.key, required this.categoryId});

  final String categoryId;

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  final Map<String, double?> _best = <String, double?>{};
  late final TrainingCategory _category;

  @override
  void initState() {
    super.initState();
    _category = findCategory(widget.categoryId) ?? trainingCategories.first;
    _loadScores();
  }

  Future<void> _loadScores() async {
    final List<Exercise> exercises = _category.exercises;
    final List<double?> bests = await Future.wait<double?>(
      exercises.map<Future<double?>>(
        (Exercise exercise) => ResultStore.instance.bestOf(exercise.id),
      ),
    );
    if (!mounted) return;

    setState(() {
      for (int i = 0; i < exercises.length; i++) {
        _best[exercises[i].id] = bests[i];
      }
    });
  }

  Future<void> _openExercise(Exercise exercise) async {
    await Navigator.of(context).pushNamed(exercise.route);
    if (!mounted) return;
    await _loadScores();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_category.title)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            Responsive.horizontalPadding(context),
            8,
            Responsive.horizontalPadding(context),
            28,
          ),
          child: Responsive.wrap(
            context,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TrainingIntro(
                  icon: _category.icon,
                  color: _category.color,
                  title: _category.title,
                  description: _category.subtitle,
                ),
                SizedBox(height: 20),
                Text(
                  '选择练习',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: Responsive.gridColumns(context),
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 1.02,
                  children: _category.exercises
                      .map<Widget>(_buildExerciseCard)
                      .toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExerciseCard(Exercise exercise) {
    final double? best = _best[exercise.id];
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InkWell(
        onTap: () => _openExercise(exercise),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Color(0x0A1F2430),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppTheme.tint(exercise.color),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(exercise.icon, color: exercise.color, size: 25),
              ),
              Spacer(),
              Text(
                exercise.title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 4),
              Text(
                exercise.subtitle,
                maxLines: 2,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 10),
              if (best != null)
                ScoreBadge(
                  label: '最佳',
                  value: exercise.formatScore(best),
                  color: exercise.color,
                )
              else
                Text(
                  '尚未体验',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xB38A90A2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
