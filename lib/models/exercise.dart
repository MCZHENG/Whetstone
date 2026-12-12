import 'package:flutter/material.dart';

/// 成绩优劣方向：反应时间是越小越好，答题/点击数是越大越好。
enum ScoreDirection { higherIsBetter, lowerIsBetter }

/// 一个训练练习的元数据。
class Exercise {
  const Exercise({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.color,
    required this.route,
    required this.scoreUnit,
    required this.scoreDirection,
  });

  final String id;
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color color;
  final String route;
  final String scoreUnit;
  final ScoreDirection scoreDirection;

  /// 统一的成绩文案，练习列表页和结果页共用同一口径。
  String formatScore(double value) {
    switch (id) {
      case 'reaction':
      case 'alternation':
        return '${value.round()} ms';
      case 'schulte':
      case 'visual_search':
        return '${value.toStringAsFixed(1)} s';
      case 'fixed_gaze':
        return '${value.toStringAsFixed(1)} cm';
      case 'nback':
      case 'finger_seq':
        return '${value.round()} %';
      default:
        return '${value.round()} $scoreUnit';
    }
  }
}

/// 首页网格中的一个训练类别，例如速读训练、记忆力训练。
/// [available] 为 false 时首页显示"即将上线"，点击不进入。
class TrainingCategory {
  const TrainingCategory({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.exercises,
    this.available = true,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<Exercise> exercises;
  final bool available;
}
