import 'dart:math';

/// 约束推理（G12）题库生成器。
///
/// 谜题模型（关键）：每个对象持有一组「属性标记」（非排列，可重复）。
/// 线索逐步缩小满足条件的候选人群；问题是「谁同时满足这组条件」。
/// 答案由 seed 唯一确定，但无线索时候选为全体——因此必须靠线索交叉排除，
/// 单条线索通常不足以定位（≥2 步档位会强制校验这一点）。
///
/// 设计纪律（前额叶训练执行标准）：
/// - seed + 档位唯一生成，可复现、可测试；
/// - 穷举校验答案唯一，禁用「答案不唯一」的伪难度；
/// - ≥2 步档位屏蔽「单条线索即定位答案」的捷径；
/// - 唯一难度杠杆是约束层数（线索数 × 推理步数）。
///
/// 任务表现 ≠ 认知能力：本文件只生成与判定谜题，不推断能力或迁移。

/// 线索类型。
enum LogicClueKind {
  has, // 某人有某属性
  lacks, // 某人没有某属性
  either, // 某人有 A 或 B 之一
}

/// 一条线索：对候选人群施加一个过滤条件。
class LogicClue {
  const LogicClue({
    required this.kind,
    required this.value,
    this.alsoValue,
  });

  final LogicClueKind kind;
  /// 属性索引（对应 values[0] 中的元素）。
  final int value;
  /// either 线索的第二属性。
  final int? alsoValue;

  @override
  String toString() => 'LogicClue($kind, v$value, also$alsoValue)';
}

/// 一道谜题。values[0] 是属性词表；people 是候选人物。
class LogicPuzzle {
  const LogicPuzzle({
    required this.level,
    required this.seed,
    required this.people,
    required this.traitWords,
    required this.clues,
    required this.goalTraits,
    required this.answer,
    required this.options,
    required this.reasoningSteps,
    required this.targetTraits,
    required this.trueWorld,
  });

  final int level;
  final int seed;
  final List<String> people;
  final List<String> traitWords;
  final List<LogicClue> clues;
  /// 问题所求的属性组合（全部满足）。
  final List<int> goalTraits;
  final int answer;
  final List<int> options;
  final int reasoningSteps;
  /// 真解中答案对象持有的全部属性（讲评用）。
  final List<int> targetTraits;
  /// 真解世界（每人属性掩码），供测试校验唯一性。
  final World trueWorld;
}

class LogicLevelConfig {
  const LogicLevelConfig({
    required this.personCount,
    required this.traitCount,
    required this.goalTraitCount,
    required this.clueCount,
    required this.minSteps,
    required this.label,
  });

  final int personCount;
  final int traitCount;
  final int goalTraitCount;
  final int clueCount;
  final int minSteps;
  final String label;
}

/// 阶梯：对象数 3→4→5→5，目标属性数 1→2→2→3，线索数 2→3→4→5。
/// 属性标记可重复，所以候选不会因「排列完备性」被一步定位。
const List<LogicLevelConfig> logicLevels = <LogicLevelConfig>[
  LogicLevelConfig(
    personCount: 3,
    traitCount: 4,
    goalTraitCount: 1,
    clueCount: 2,
    minSteps: 1,
    label: '入门',
  ),
  LogicLevelConfig(
    personCount: 3,
    traitCount: 5,
    goalTraitCount: 2,
    clueCount: 3,
    minSteps: 2,
    label: '基础',
  ),
  LogicLevelConfig(
    personCount: 4,
    traitCount: 6,
    goalTraitCount: 2,
    clueCount: 4,
    minSteps: 3,
    label: '标准',
  ),
  LogicLevelConfig(
    personCount: 5,
    traitCount: 7,
    goalTraitCount: 3,
    clueCount: 5,
    minSteps: 3,
    label: '进阶',
  ),
];

const List<String> _peoplePool = <String>[
  '小林',
  '小陈',
  '小王',
  '小赵',
  '小孙',
];
const List<String> _traitPool = <String>[
  '戴眼镜',
  '穿红衣',
  '喜欢茶',
  '养猫',
  '背双肩包',
  '留短发',
  '戴帽子',
];

/// 一个候选世界：每个人持有的属性集合（位掩码）。
typedef World = List<int>;

int _bit(int trait) => 1 << trait;

bool _holds(World w, int person, LogicClue clue) {
  final int mask = w[person];
  switch (clue.kind) {
    case LogicClueKind.has:
      return mask & _bit(clue.value) != 0;
    case LogicClueKind.lacks:
      return mask & _bit(clue.value) == 0;
    case LogicClueKind.either:
      return mask & _bit(clue.value) != 0 ||
          mask & _bit(clue.alsoValue!) != 0;
  }
}

/// 满足全部线索的人选集合——线索是唯一信息来源，问题问「谁符合全部描述」。
Set<int> answerCandidates(
  LogicLevelConfig cfg,
  List<LogicClue> clues,
  World world,
) {
  final Set<int> result = <int>{};
  for (int p = 0; p < world.length; p++) {
    bool ok = true;
    for (final LogicClue c in clues) {
      if (!_holds(world, p, c)) {
        ok = false;
        break;
      }
    }
    if (ok) result.add(p);
  }
  return result;
}

/// 生成一道谜题。返回 null 表示该 seed 未达标，调用方换 seed 重试。
LogicPuzzle? tryGeneratePuzzle(int seed, int level) {
  if (level < 1 || level > logicLevels.length) return null;
  final LogicLevelConfig cfg = logicLevels[level - 1];
  final Random rng = Random(seed);
  final int n = cfg.personCount;

  final List<String> people = _peoplePool.sublist(0, n);
  final List<String> traitWords = _traitPool.sublist(0, cfg.traitCount);

  // 1. 真解：随机选答案对象，随机给它一组目标属性；其他人随机分配属性。
  final int answer = rng.nextInt(n);
  final List<int> traitOrder =
      List<int>.generate(cfg.traitCount, (int i) => i)..shuffle(rng);
  final List<int> goalTraits =
      traitOrder.sublist(0, cfg.goalTraitCount)..sort();
  final World world = List<int>.generate(n, (_) => 0);
  for (final int g in goalTraits) {
    world[answer] |= _bit(g);
  }
  // 其他人的属性随机生成，但保证不持有「全部目标属性」（否则答案不唯一）。
  for (int p = 0; p < n; p++) {
    if (p == answer) continue;
    for (int t = 0; t < cfg.traitCount; t++) {
      if (rng.nextDouble() < 0.45) world[p] |= _bit(t);
    }
    // 去掉某人意外凑齐全部目标属性的情况。
    bool allGoal = true;
    for (final int g in goalTraits) {
      if (world[p] & _bit(g) == 0) {
        allGoal = false;
        break;
      }
    }
    if (allGoal) {
      world[p] &= ~_bit(goalTraits.first);
    }
  }

  // 2. 候选线索池：从答案对象的真实属性派生，保证为真。
  final List<LogicClue> pool = <LogicClue>[];
  for (int t = 0; t < cfg.traitCount; t++) {
    pool.add(world[answer] & _bit(t) != 0
        ? LogicClue(kind: LogicClueKind.has, value: t)
        : LogicClue(kind: LogicClueKind.lacks, value: t));
  }
  for (int a = 0; a < cfg.traitCount; a++) {
    for (int b = a + 1; b < cfg.traitCount; b++) {
      if ((world[answer] & _bit(a) != 0) || (world[answer] & _bit(b) != 0)) {
        pool.add(LogicClue(kind: LogicClueKind.either, value: a, alsoValue: b));
      }
    }
  }
  pool.shuffle(rng);

  // 3. 贪心挑选：每条线索必须收窄候选集合；≥2 步档位屏蔽捷径。
  final bool blockShortcut = cfg.minSteps >= 2;
  final List<LogicClue> chosen = <LogicClue>[];
  int current = answerCandidates(cfg, chosen, world).length;
  for (final LogicClue c in pool) {
    if (chosen.length >= cfg.clueCount) break;
    if (current == 1 && chosen.length >= cfg.minSteps) break;
    if (blockShortcut &&
        answerCandidates(cfg, <LogicClue>[c], world).length == 1) {
      continue;
    }
    final int next = answerCandidates(
      cfg,
      <LogicClue>[...chosen, c],
      world,
    ).length;
    if (next < current) {
      chosen.add(c);
      current = next;
    }
  }
  if (current != 1) return null;
  if (chosen.length < cfg.minSteps) return null;

  // 4. 二次防捷径校验。
  if (blockShortcut) {
    for (final LogicClue c in chosen) {
      if (answerCandidates(cfg, <LogicClue>[c], world).length == 1) {
        return null;
      }
    }
  }

  final List<int> options = List<int>.generate(n, (int i) => i)..shuffle(rng);
  final List<int> targetTraits = <int>[];
  for (int t = 0; t < cfg.traitCount; t++) {
    if (world[answer] & _bit(t) != 0) targetTraits.add(t);
  }

  return LogicPuzzle(
    level: level,
    seed: seed,
    people: people,
    traitWords: traitWords,
    clues: chosen,
    goalTraits: goalTraits,
    answer: answer,
    options: options,
    reasoningSteps: chosen.length,
    targetTraits: targetTraits,
    trueWorld: world,
  );
}

/// 生成一轮谜题。
List<LogicPuzzle> generateLogicPuzzles(
  int seed,
  int level, {
  int count = 8,
}) {
  final List<LogicPuzzle> puzzles = <LogicPuzzle>[];
  for (int i = 0; puzzles.length < count && i < 600; i++) {
    final LogicPuzzle? p = tryGeneratePuzzle(seed + i * 7919, level);
    if (p != null) puzzles.add(p);
  }
  return puzzles;
}

/// 校验答案唯一：真解世界中，恰有答案对象满足全部线索。
bool hasUniqueAnswer(LogicPuzzle p) {
  final cfg = logicLevels[p.level - 1];
  final Set<int> candidates = answerCandidates(cfg, p.clues, p.trueWorld);
  return candidates.length == 1 && candidates.contains(p.answer);
}

/// 线索文字。
String describeClue(LogicClue clue, LogicPuzzle p) {
  final String a = p.traitWords[clue.value];
  switch (clue.kind) {
    case LogicClueKind.has:
      return '这个人有$a';
    case LogicClueKind.lacks:
      return '这个人没有$a';
    case LogicClueKind.either:
      return '这个人有$a或${p.traitWords[clue.alsoValue!]}';
  }
}

/// 问题文字。
String describeQuestion(LogicPuzzle p) => '谁符合以上全部描述？';
