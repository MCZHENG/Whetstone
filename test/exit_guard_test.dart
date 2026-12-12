import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 锁定「所有训练页路由都包了退出守卫」这一约定。
/// 直接从源码文本解析，避免引入 Widget 树测试依赖。
void main() {
  test('训练页与测评页路由统一包 TrainingExitGuard', () {
    final File file = File('lib/app.dart');
    final String source = file.readAsStringSync();

    // 这些顶层路由不应包守卫（浏览态页面）
    const List<String> browseRoutes = <String>[
      'home',
      'stats',
      'aboutEfficacy',
      'category',
    ];

    // 从 routes map 里抓所有 AppRoutes.xxx 条目及其后续内容，直到下一项
    final RegExp routePattern = RegExp(
      r'AppRoutes\.(\w+):.*?(?=\n        AppRoutes\.|\n      \},)',
      dotAll: true,
    );

    final Iterable<RegExpMatch> matches = routePattern.allMatches(source);
    expect(matches.length, greaterThanOrEqualTo(35),
        reason: '应能解析出全部路由');

    final List<String> guarded = <String>[];
    final List<String> unguardedTraining = <String>[];

    for (final RegExpMatch match in matches) {
      final String name = match.group(1)!;
      final String body = match.group(0)!;
      final bool hasGuard = body.contains('TrainingExitGuard(');
      if (hasGuard) {
        guarded.add(name);
      } else if (!browseRoutes.contains(name)) {
        unguardedTraining.add(name);
      }
    }

    expect(unguardedTraining, isEmpty,
        reason: '以下训练路由未包退出守卫：${unguardedTraining.join(', ')}');
    expect(guarded.length, greaterThanOrEqualTo(35),
        reason: '守卫数量应覆盖 34 项训练 + 初始测评');
  });

  test('浏览态首页与统计页不包退出守卫', () {
    final String source = File('lib/app.dart').readAsStringSync();
    for (final String route in <String>['home', 'stats', 'category']) {
      final RegExpMatch? match = RegExp(
        r'AppRoutes\.' + route + r':.*?(?=\n        AppRoutes\.|\n      \},)',
        dotAll: true,
      ).firstMatch(source);
      expect(match, isNotNull, reason: '应找到 $route 路由');
      expect(match!.group(0)!, isNot(contains('TrainingExitGuard')),
          reason: '$route 是浏览态页面，不应包守卫');
    }
  });
}
