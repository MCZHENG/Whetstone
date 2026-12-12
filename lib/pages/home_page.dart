import 'package:flutter/material.dart';

import '../data/exercises.dart';
import '../models/exercise.dart';
import '../services/daily_plan_service.dart';
import '../services/sound_service.dart';
import '../storage/result_store.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';

/// 工具区单个入口的元数据。
class _ToolEntry {
  const _ToolEntry({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
}

/// 首页：网格展示不同训练类别，点击图标进入对应类别的练习列表。
class HomePage extends StatefulWidget {
  HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _totalSessions = 0;
  DailyPlan? _plan;

  @override
  void initState() {
    super.initState();
    _loadTotal();
    _loadPlan();
  }

  Future<void> _loadTotal() async {
    final int total = await ResultStore.instance.totalSessions;
    if (!mounted) return;
    setState(() => _totalSessions = total);
  }

  Future<void> _loadPlan() async {
    final DailyPlan plan = await DailyPlanService.load();
    if (!mounted) return;
    setState(() => _plan = plan);
  }

  Future<void> _toggleTheme() async {
    await AppTheme.setDarkMode(!AppTheme.darkMode);
  }

  Future<void> _toggleSound() async {
    await SoundService.setEnabled(!SoundService.enabled);
    if (mounted) setState(() {});
  }

  Future<void> _openCategory(TrainingCategory category) async {
    if (!category.available) return;
    await Navigator.of(context).pushNamed(
      AppRoutes.category,
      arguments: category.id,
    );
    if (!mounted) return;
    await _loadTotal();
    await _loadPlan();
  }

  Future<void> _openExercise(String id) async {
    final Exercise? exercise = findExercise(id);
    if (exercise == null) return;
    await Navigator.of(context).pushNamed(exercise.route);
    if (!mounted) return;
    await _loadTotal();
    await _loadPlan();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppTheme.pagePadding,
            16,
            AppTheme.pagePadding,
            32,
          ),
          child: Responsive.wrap(
            context,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildHero(),
                SizedBox(height: 12),
                _buildToolRow(),
                SizedBox(height: 16),
                _buildDailyPlan(),
                SizedBox(height: 28),
                Row(
                  children: <Widget>[
                    Text(
                      '选择训练',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6),
                GridView.count(
                  crossAxisCount: Responsive.gridColumns(context),
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 1.02,
                  children: trainingCategories
                      .map<Widget>(_buildCategoryCard)
                      .toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      padding: EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          // 深色模式用更深的紫，避免大面积亮紫刺眼
          colors: AppTheme.darkMode
              ? <Color>[Color(0xFF312E81), Color(0xFF4C1D95)]
              : <Color>[Color(0xFF4F46E5), Color(0xFF7C3AED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Color(0x33FFFFFF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              SizedBox(width: 10),
              Text(
                '砺石',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Spacer(),
            ],
          ),
          SizedBox(height: 18),
          Text(
            '每一次练习，\n都在打磨更好的自己。',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              height: 1.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 18),
          Row(
            children: <Widget>[
              Icon(
                Icons.insights_rounded,
                color: Color(0xCCFFFFFF),
                size: 16,
              ),
              SizedBox(width: 6),
              Text(
                '累计训练 $_totalSessions 次',
                style: TextStyle(
                  color: Color(0xE6FFFFFF),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 工具区：把原先藏在 Hero 右上角的小图标提升为带文字的显性入口。
  Widget _buildToolRow() {
    final List<_ToolEntry> tools = <_ToolEntry>[
      _ToolEntry(
        icon: Icons.show_chart_rounded,
        label: '成长统计',
        color: AppTheme.primary,
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.stats),
      ),
      _ToolEntry(
        icon: Icons.assessment_rounded,
        label: '初始测评',
        color: AppTheme.levelTest,
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.assessment),
      ),
      _ToolEntry(
        icon: Icons.help_outline_rounded,
        label: '效果说明',
        color: AppTheme.search,
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.aboutEfficacy),
      ),
      _ToolEntry(
        icon: AppTheme.darkMode
            ? Icons.light_mode_rounded
            : Icons.dark_mode_rounded,
        label: AppTheme.darkMode ? '浅色模式' : '深色模式',
        color: AppTheme.holistic,
        onTap: _toggleTheme,
      ),
      _ToolEntry(
        icon: SoundService.enabled
            ? Icons.volume_up_rounded
            : Icons.volume_off_rounded,
        label: SoundService.enabled ? '音效开' : '音效关',
        color: SoundService.enabled ? AppTheme.handEye : AppTheme.waiting,
        onTap: _toggleSound,
      ),
    ];

    return Row(
      children: tools
          .map<Widget>((_ToolEntry entry) =>
              Expanded(child: _toolTile(entry)))
          .toList(),
    );
  }

  Widget _toolTile(_ToolEntry entry) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InkWell(
        onTap: entry.onTap,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Container(
          // 整块可点，触控热区远超 48dp 标准
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
          child: Column(
            children: <Widget>[
              Icon(entry.icon, size: 22, color: entry.color),
              const SizedBox(height: 6),
              Text(
                entry.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 今日 3 项训练计划卡片（M-08）。
  Widget _buildDailyPlan() {
    final DailyPlan? plan = _plan;
    if (plan == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.today_rounded, size: 18, color: AppTheme.primary),
              SizedBox(width: 8),
              Text(
                '今日 3 项',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              Spacer(),
              if (plan.streak > 0)
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.tint(AppTheme.reaction),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '连续 ${plan.streak} 天',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.reaction,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 4),
          Text(
            '已完成 ${plan.completedCount} / 3 · 预计 8 分钟',
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
          SizedBox(height: 12),
          ...plan.ids.map<Widget>((String id) {
            final Exercise? exercise = findExercise(id);
            if (exercise == null) return const SizedBox.shrink();
            final bool done = plan.isDone(id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () => _openExercise(id),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: done ? AppTheme.divider : AppTheme.tint(exercise.color),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        done
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        size: 20,
                        color: done ? AppTheme.textSecondary : exercise.color,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          exercise.title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: done
                                ? AppTheme.textSecondary
                                : AppTheme.textPrimary,
                            decoration: done
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppTheme.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(TrainingCategory category) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InkWell(
        onTap: () => _openCategory(category),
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
                  color: category.available
                      ? AppTheme.tint(category.color)
                      : AppTheme.divider,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  category.icon,
                  color: category.available
                      ? category.color
                      : AppTheme.textSecondary,
                  size: 25,
                ),
              ),
              Spacer(),
              Text(
                category.title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: category.available
                      ? AppTheme.textPrimary
                      : AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 4),
              Text(
                category.subtitle,
                maxLines: 2,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: 10),
              if (category.available)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.tint(category.color),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${category.exercises.length} 项练习',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: category.color,
                    ),
                  ),
                )
              else
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '即将上线',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
