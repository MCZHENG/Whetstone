import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/data/passages.dart';

Matcher _inRange(int min, int max) =>
    allOf(greaterThanOrEqualTo(min), lessThanOrEqualTo(max));

void main() {
  group('速读语料库', () {
    test('规模达到 100 篇', () {
      expect(kPassages.length, greaterThanOrEqualTo(100));
    });

    test('标题唯一', () {
      final Set<String> titles = <String>{};
      for (final Passage p in kPassages) {
        expect(titles.add(p.title), isTrue, reason: '重复标题：${p.title}');
      }
    });

    test('正文长度符合速读训练要求', () {
      for (final Passage p in kPassages) {
        expect(p.charCount, _inRange(150, 380),
            reason: '${p.title} 正文 ${p.charCount} 字');
      }
    });

    test('每篇 4 道题、3 选项、答案下标合法', () {
      for (final Passage p in kPassages) {
        expect(p.questions.length, 4, reason: '${p.title} 题目数');
        for (final PassageQuestion q in p.questions) {
          expect(q.options.length, 3, reason: '${p.title} 选项数');
          expect(q.answer, _inRange(0, 2), reason: '${p.title} 答案下标');
          expect(q.options.toSet().length, 3, reason: '${p.title} 选项重复');
          expect(q.question.trim().isNotEmpty, isTrue);
        }
      }
    });

    test('答案下标分布均衡（三种下标都出现）', () {
      final Set<int> answers = <int>{};
      for (final Passage p in kPassages) {
        for (final PassageQuestion q in p.questions) {
          answers.add(q.answer);
        }
      }
      expect(answers, <int>{0, 1, 2});
    });

    test('随机抽篇可避开指定标题', () {
      final Passage first = kPassages.first;
      for (int i = 0; i < 20; i++) {
        final Passage picked =
            pickPassage(Random(i), excludeTitle: first.title);
        expect(picked.title, isNot(first.title));
      }
    });
  });
}
