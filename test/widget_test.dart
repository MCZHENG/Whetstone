import 'package:flutter_test/flutter_test.dart';

import 'package:whetstone/app.dart';
import 'package:whetstone/data/exercises.dart';
import 'package:whetstone/models/exercise.dart';

void main() {
  testWidgets('首页展示训练类别入口', (WidgetTester tester) async {
    await tester.pumpWidget(const WhetstoneApp());
    await tester.pumpAndSettle();

    expect(find.text('速读训练'), findsOneWidget);
    expect(find.text('专注力训练'), findsOneWidget);
    expect(find.text('记忆力训练'), findsOneWidget);
    expect(find.text('瞬时记忆训练'), findsOneWidget);
    expect(find.text('脑力训练'), findsOneWidget);
    expect(find.text('动态视力训练'), findsOneWidget);
  });

  testWidgets('速读类别包含固定点凝视与眼动追踪', (WidgetTester tester) async {
    await tester.pumpWidget(const WhetstoneApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('速读训练'));
    await tester.pumpAndSettle();

    expect(find.text('固定点凝视'), findsOneWidget);
    expect(find.text('眼动追踪'), findsOneWidget);
  });

  test('速读类别包含闭环训练（12 项）', () {
    final TrainingCategory? speed = findCategory('speed');
    expect(speed, isNotNull);
    expect(speed!.exercises.length, 12);
    expect(
      speed.exercises.any((Exercise e) => e.id == 'text_schulte'),
      isTrue,
      reason: '文字舒尔特应已加入速读类别',
    );
    expect(
      speed.exercises.any((Exercise e) => e.id == 'span_widen'),
      isTrue,
      reason: '视幅外扩（精英特式）应已加入速读类别',
    );
    expect(
      speed.exercises.map((Exercise e) => e.id),
      containsAll(<String>[
        'speed_practice',
        'level_test',
        'anti_sub',
        'holistic',
      ]),
      reason: '速读闭环四项（实战/水平测试/消除音读/整体感知）应已加入',
    );
  });

  test('动态视力类别包含四个模块', () {
    final TrainingCategory? vision = findCategory('vision');
    expect(vision, isNotNull);
    expect(vision!.exercises.length, 4);
    expect(vision.exercises.map((e) => e.id), containsAll(<String>[
      'smooth_pursuit',
      'saccade',
      'dynamic_target',
      'vor',
    ]));
  });

  test('瞬时记忆与记忆力类别各自独立成类', () {
    final TrainingCategory? instant = findCategory('instant');
    final TrainingCategory? memory = findCategory('memory');
    expect(instant, isNotNull);
    expect(memory, isNotNull);
    expect(instant!.exercises.length, 4);
    expect(instant.exercises.map((e) => e.id), containsAll(<String>[
      'flash_matrix',
      'digit_span',
      'nback',
      'chunking',
    ]));
    expect(memory!.exercises.length, 3);
    expect(memory.exercises.map((e) => e.id), containsAll(<String>[
      'active_recall',
      'pair_assoc',
      'palace',
    ]));
  });

  test('脑力类别包含九个练习（含追光命中与线索推理）', () {
    final TrainingCategory? brain = findCategory('brain');
    expect(brain, isNotNull);
    expect(brain!.exercises.length, 9);
    expect(brain.exercises.map((e) => e.id), containsAll(<String>[
      'reaction',
      'math',
      'tap',
      'task_switch',
      'rotation',
      'finger_seq',
      'alternation',
      'hand_eye',
      'logic',
    ]));
  });
}
