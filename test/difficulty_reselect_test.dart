import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/data/exercises.dart';
import 'package:whetstone/theme/app_theme.dart';
import 'package:whetstone/widgets/common.dart';

Widget _sheetHost({required bool showDifficultyButton}) {
  return MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (BuildContext context) => Center(
          child: TextButton(
            onPressed: () {
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (BuildContext routeContext) => Scaffold(
                    body: ResultSheet(
                      title: '测试完成',
                      scoreText: '10',
                      details: const <String>['测试详情'],
                      bestText: '历史最佳：10',
                      improved: false,
                      color: AppTheme.primary,
                      onRetry: () {},
                      showDifficultyButton: showDifficultyButton,
                    ),
                  ),
                ),
              );
            },
            child: const Text('打开结果页'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('结果页调整难度入口', () {
    test('只有带难度选择器的训练才显示入口', () {
      expect(
        difficultyConfigurableExercises,
        containsAll(<String>[
          'eye_tracking',
          'flash_matrix',
          'hand_eye',
          'logic',
          'nback',
        ]),
      );
      expect(
        difficultyConfigurableExercises,
        isNot(contains('stroop')),
        reason: '色词干扰没有难度选择器，不该出现空按钮',
      );
    });

    testWidgets('开启时显示「调整难度」，点击后只关闭结果层', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_sheetHost(showDifficultyButton: true));
      await tester.tap(find.text('打开结果页'));
      await tester.pumpAndSettle();

      expect(find.text('调整难度'), findsOneWidget);
      expect(find.text('再来一次'), findsOneWidget);
      expect(find.text('返回首页'), findsOneWidget);

      await tester.tap(find.text('调整难度'));
      await tester.pumpAndSettle();

      expect(find.text('打开结果页'), findsOneWidget);
      expect(find.text('再来一次'), findsNothing);
    });

    testWidgets('未开启时不显示「调整难度」', (WidgetTester tester) async {
      await tester.pumpWidget(_sheetHost(showDifficultyButton: false));
      await tester.tap(find.text('打开结果页'));
      await tester.pumpAndSettle();

      expect(find.text('调整难度'), findsNothing);
      expect(find.text('再来一次'), findsOneWidget);
    });
  });
}
