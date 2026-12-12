import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/data/logic_puzzles.dart';

void main() {
  group('线索推理 · 档位结构', () {
    test('四档依次为入门/基础/标准/进阶', () {
      expect(logicLevels.map((LogicLevelConfig c) => c.label).toList(),
          <String>['入门', '基础', '标准', '进阶']);
      expect(logicLevels[0].personCount, lessThan(logicLevels[2].personCount));
      expect(logicLevels[0].goalTraitCount, lessThan(logicLevels[3].goalTraitCount));
      expect(logicLevels[0].clueCount, lessThan(logicLevels[3].clueCount));
      expect(logicLevels[0].minSteps, lessThan(logicLevels[2].minSteps));
    });
  });

  group('线索推理 · 生成与唯一性', () {
    test('四档均可生成 8 题一轮', () {
      for (int level = 1; level <= 4; level++) {
        final List<LogicPuzzle> puzzles = generateLogicPuzzles(20261207, level);
        expect(puzzles.length, 8, reason: '第 $level 档应生成 8 题');
        for (final LogicPuzzle p in puzzles) {
          expect(p.level, level);
          expect(p.clues, isNotEmpty);
          expect(p.options.length, logicLevels[level - 1].personCount);
          expect(p.goalTraits.length, logicLevels[level - 1].goalTraitCount);
        }
      }
    });

    test('每道题答案唯一可判', () {
      for (int level = 1; level <= 4; level++) {
        for (final LogicPuzzle p in generateLogicPuzzles(99, level)) {
          expect(hasUniqueAnswer(p), isTrue,
              reason: 'L$level seed=${p.seed} 答案应唯一');
        }
      }
    });

    test('同一 seed + 档位可复现', () {
      final List<LogicPuzzle> a = generateLogicPuzzles(12345, 3);
      final List<LogicPuzzle> b = generateLogicPuzzles(12345, 3);
      expect(a.length, b.length);
      for (int i = 0; i < a.length; i++) {
        expect(a[i].clues.map((LogicClue c) => c.toString()).toList(),
            b[i].clues.map((LogicClue c) => c.toString()).toList());
        expect(a[i].answer, b[i].answer);
        expect(a[i].options, b[i].options);
      }
    });

    test('不同 seed 生成不同题目', () {
      final List<LogicPuzzle> a = generateLogicPuzzles(1, 2);
      final List<LogicPuzzle> b = generateLogicPuzzles(999, 2);
      expect(a, isNotEmpty);
      expect(b, isNotEmpty);
      expect(a.first.clues.map((LogicClue c) => c.toString()).toList(),
          isNot(b.first.clues.map((LogicClue c) => c.toString()).toList()));
    });

    test('答案在选项内且选项不重复', () {
      for (int level = 1; level <= 4; level++) {
        for (final LogicPuzzle p in generateLogicPuzzles(7, level)) {
          expect(p.answer, greaterThanOrEqualTo(0));
          expect(p.answer, lessThan(p.options.length));
          expect(p.options, contains(p.answer));
          expect(p.options.toSet().length, p.options.length);
        }
      }
    });
  });

  group('线索推理 · 防捷径与文案', () {
    test('目标属性全部为真解对象持有', () {
      for (final LogicPuzzle p in generateLogicPuzzles(808, 3)) {
        for (final int g in p.goalTraits) {
          expect(p.targetTraits, contains(g));
        }
      }
    });

    test('线索交叉排除后只有一个人的特征全部吻合', () {
      for (int level = 1; level <= 4; level++) {
        for (final LogicPuzzle p in generateLogicPuzzles(20261207, level)) {
          final Set<int> match = <int>{};
          for (int person = 0; person < p.people.length; person++) {
            final int mask = p.trueWorld[person];
            bool ok = true;
            for (final LogicClue c in p.clues) {
              final bool has = mask & (1 << c.value) != 0;
              final bool pass = switch (c.kind) {
                LogicClueKind.has => has,
                LogicClueKind.lacks => !has,
                LogicClueKind.either =>
                  has || mask & (1 << c.alsoValue!) != 0,
              };
              if (!pass) {
                ok = false;
                break;
              }
            }
            if (ok) match.add(person);
          }
          expect(match, <int>{p.answer},
              reason: 'L$level seed=${p.seed} 应恰有答案一人吻合');
        }
      }
    });

    test('每道题至少 minSteps 条线索', () {
      for (int level = 1; level <= 4; level++) {
        for (final LogicPuzzle p in generateLogicPuzzles(555, level)) {
          expect(p.clues.length,
              greaterThanOrEqualTo(logicLevels[level - 1].minSteps));
        }
      }
    });

    test('问题与线索文案非空且可读', () {
      for (final LogicPuzzle p in generateLogicPuzzles(808, 3)) {
        final String q = describeQuestion(p);
        expect(q.contains('谁'), isTrue);
        expect(q.endsWith('？'), isTrue);
        for (final LogicClue c in p.clues) {
          expect(describeClue(c, p).trim(), isNotEmpty);
        }
      }
    });
  });
}
