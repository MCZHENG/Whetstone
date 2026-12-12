import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:whetstone/widgets/common.dart';

void main() {
  testWidgets('LevelSelector 窄屏下 6 个四字标签自动折行且不溢出', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: LevelSelector(
              labels: const <String>[
                '左右扫视',
                '画圈',
                '蛇形',
                '画8字',
                '文字横移',
                '文字纵移',
              ],
              selected: 0,
              color: Colors.indigo,
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );

    // 无溢出 / 无异常即说明标签没有被挤到折行报错。
    expect(tester.takeException(), isNull);
    // 每一行文字都必须单行显示（maxLines: 1 + softWrap: false）。
    for (final String label in <String>[
      '左右扫视',
      '画圈',
      '蛇形',
      '画8字',
      '文字横移',
      '文字纵移',
    ]) {
      final Text text = tester.widget<Text>(find.text(label));
      expect(text.maxLines, 1, reason: '$label 应为单行');
      expect(text.softWrap, isFalse, reason: '$label 不应软换行');
    }
  });
}
