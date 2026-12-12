import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/services/feedback_service.dart';

void main() {
  group('主观快评 · 钳制与信号识别', () {
    test('评分钳制到 1–5', () {
      expect(clampRating(0), 1);
      expect(clampRating(-3), 1);
      expect(clampRating(3), 3);
      expect(clampRating(6), 5);
      expect(clampRating(99), 5);
    });

    test('太易信号：轻松且准确率高', () {
      expect(isTooEasy(effort: 2, accuracy: 90), isTrue);
      expect(isTooEasy(effort: 2, accuracy: null), isTrue);
      expect(isTooEasy(effort: 3, accuracy: 90), isFalse);
      expect(isTooEasy(effort: 1, accuracy: 70), isFalse);
    });

    test('太吃力信号：吃力且准确率偏低', () {
      expect(isTooHard(effort: 4, accuracy: 60), isTrue);
      expect(isTooHard(effort: 5, accuracy: null), isTrue);
      expect(isTooHard(effort: 4, accuracy: 85), isFalse);
      expect(isTooHard(effort: 2, accuracy: 50), isFalse);
    });

    test('快评 JSON 往返保留三维评分', () {
      const SubjectiveFeedback f = SubjectiveFeedback(
        effort: 4,
        focus: 5,
        enjoyment: 2,
      );
      final SubjectiveFeedback back =
          SubjectiveFeedback.fromJson(f.toJson());
      expect(back.effort, 4);
      expect(back.focus, 5);
      expect(back.enjoyment, 2);
    });
  });

  group('结果页讲评 · 功能标注与改进点', () {
    test('手眼协调训练标注为视觉-运动整合，非工作记忆', () {
      expect(coachingFunctionLabel('hand_eye'), contains('手眼协调'));
      expect(coachingFunctionLabel('hand_eye'), isNot(contains('工作记忆')));
    });

    test('每项训练都有功能标注，未知 id 有通用回退', () {
      for (final String id in coachingFunctionLabels.keys) {
        expect(coachingFunctionLabel(id), isNotEmpty);
      }
      expect(coachingFunctionLabel('unknown_id'), isNotEmpty);
    });

    test('太易给升档建议、太吃力给降速建议', () {
      final String easyTip = coachingTip(
        improved: true,
        accuracy: 95,
        feedback: const SubjectiveFeedback(
          effort: 1,
          focus: 4,
          enjoyment: 3,
        ),
      );
      expect(easyTip, contains('升一档'));

      final String hardTip = coachingTip(
        improved: false,
        accuracy: 55,
        feedback: const SubjectiveFeedback(
          effort: 5,
          focus: 3,
          enjoyment: 2,
        ),
      );
      expect(hardTip, contains('稳'));
    });

    test('无快评时按准确率/破纪录给建议', () {
      expect(
        coachingTip(improved: false, accuracy: 95),
        contains('提速'),
      );
      expect(
        coachingTip(improved: false, accuracy: 40),
        contains('60%'),
      );
      expect(
        coachingTip(improved: true, accuracy: 75),
        contains('个人最佳'),
      );
      expect(
        coachingTip(improved: false, accuracy: 75),
        isNotEmpty,
      );
    });
  });
}
