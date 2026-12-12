import 'package:flutter/material.dart';

import '../models/exercise.dart';
import '../theme/app_theme.dart';

/// 路由名集中定义，避免字符串散落在各页面。
class AppRoutes {
  static const String home = '/';
  static const String category = '/category';
  static const String stats = '/stats';
  static const String assessment = '/assessment';
  static const String aboutEfficacy = '/about-efficacy';
  // 速读训练（资料库「速读训练卡组」+ 视幅扩大）
  static const String eyeTracking = '/speed/eye-tracking';
  static const String fixedGaze = '/speed/fixed-gaze';
  static const String schulte = '/speed/schulte';
  static const String textSchulte = '/speed/text-schulte';
  static const String spanFlash = '/speed/span-flash';
  static const String noRegression = '/speed/no-regression';
  static const String spanExpand = '/speed/span-expand';
  static const String spanWiden = '/speed/span-widen';
  static const String speedPractice = '/speed/practice';
  static const String levelTest = '/speed/level-test';
  static const String antiSub = '/speed/anti-sub';
  static const String holistic = '/speed/holistic';
  // 专注力训练（资料库「专注力训练卡」）
  static const String breathing = '/focus/breathing';
  static const String pomodoro = '/focus/pomodoro';
  static const String visualSearch = '/focus/visual-search';
  static const String stroop = '/focus/stroop';
  // 瞬时记忆训练（资料库「瞬时记忆训练卡」四模块）
  static const String flashMatrix = '/memory/flash-matrix';
  static const String digitSpan = '/memory/digit-span';
  static const String nback = '/memory/nback';
  static const String chunking = '/memory/chunking';
  // 记忆力训练（资料库「记忆力训练卡」）
  static const String activeRecall = '/memory/active-recall';
  static const String pairAssoc = '/memory/pair-assoc';
  static const String palace = '/memory/palace';
  // 动态视力训练（资料库「动态视力训练卡」）
  static const String smoothPursuit = '/vision/smooth-pursuit';
  static const String saccade = '/vision/saccade';
  static const String dynamicTarget = '/vision/dynamic-target';
  static const String vor = '/vision/vor';
  // 脑力训练（资料库「脑力训练卡」+「手脑协调训练卡」）
  static const String reaction = '/brain/reaction';
  static const String math = '/brain/math';
  static const String tap = '/brain/tap';
  static const String taskSwitch = '/brain/task-switch';
  static const String rotation = '/brain/rotation';
  static const String fingerSeq = '/brain/finger-seq';
  static const String alternation = '/brain/alternation';
  static const String handEye = '/brain/hand-eye';
  static const String logic = '/brain/logic';
}

/// 结果页提供「调整难度」入口的训练。
/// 只收录训练页本身有难度/参数选择器的项目，避免无难度可设的训练出现空按钮。
/// 与 `LevelSelector` 所在页面一一对应；新增带难度选择器的训练时记得同步。
const Set<String> difficultyConfigurableExercises = <String>{
  // 速读
  'eye_tracking',
  'span_flash',
  'no_regression',
  'anti_sub',
  // 专注力
  'pomodoro',
  // 瞬时记忆
  'flash_matrix',
  'digit_span',
  'nback',
  'chunking',
  // 动态视力
  'smooth_pursuit',
  'saccade',
  'dynamic_target',
  'vor',
  // 脑力
  'finger_seq',
  'hand_eye',
  'logic',
};

/// 首页网格的训练类别。
final List<TrainingCategory> trainingCategories = <TrainingCategory>[
  TrainingCategory(
    id: 'speed',
    title: '速读训练',
    subtitle: '眼动 / 视幅 / 成块 / 不回读 · 每日 10 分钟',
    icon: Icons.speed_rounded,
    color: AppTheme.primary,
    exercises: <Exercise>[
      Exercise(
        id: 'eye_tracking',
        title: '眼动追踪',
        subtitle: '盯住引导点，眼睛不回跳',
        description:
            '红点是节奏器，眼睛全程跟住它。左右扫视 / 画圈 / 蛇形 / 画 8 字 / 文字横移 / 文字纵移六种轨迹，最后两种沿真实文本行移动，更贴近阅读。慢/中/快三档，跟丢就放慢。练的是眼动控制与一次读懂；回视本身是理解的保护机制，这里只是减少依赖。',
        icon: Icons.remove_red_eye_rounded,
        color: AppTheme.eye,
        route: AppRoutes.eyeTracking,
        scoreUnit: '档',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'fixed_gaze',
        title: '固定点凝视',
        subtitle: '盯住中心，用余光扩大清晰范围',
        description:
            '盯住中心字保持眼球不动，用余光辨认上下左右 1～2 厘米范围内的字。答对就把范围往外扩一档，练的是外围视野。',
        icon: Icons.gps_fixed_rounded,
        color: AppTheme.fixedGaze,
        route: AppRoutes.fixedGaze,
        scoreUnit: 'cm',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'schulte',
        title: '舒尔特方格',
        subtitle: '按序点数字，扩大视幅',
        description:
            '眼睛尽量固定在中心，用余光找数字，从 1 依次点完。3×3 到 6×6，格子越大越练外围视野。参考：5×5 优秀 <30s，达标 <70s。',
        icon: Icons.grid_view_rounded,
        color: AppTheme.schulte,
        route: AppRoutes.schulte,
        scoreUnit: 's',
        scoreDirection: ScoreDirection.lowerIsBetter,
      ),
      Exercise(
        id: 'text_schulte',
        title: '文字舒尔特',
        subtitle: '按句子顺序点出打散的字',
        description:
            '先读一句话，再在打散的字格里按原顺序逐个点出，已点的字会划掉。用余光扫描而不是逐格盯着找，练定向搜索与阅读的结合。3×3 到 5×5，句子随档位变长。',
        icon: Icons.text_fields_rounded,
        color: AppTheme.chunk,
        route: AppRoutes.textSchulte,
        scoreUnit: 's',
        scoreDirection: ScoreDirection.lowerIsBetter,
      ),
      Exercise(
        id: 'span_flash',
        title: '视幅闪示',
        subtitle: '一眼抓住一串字符',
        description:
            '字符只闪一下，别逐字读，试着整团看进去再回忆。每次 3–7 字，闪现 0.8/0.5/0.3 秒，连对 5 次升一档。',
        icon: Icons.flashlight_on_rounded,
        color: AppTheme.flash,
        route: AppRoutes.spanFlash,
        scoreUnit: '档',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'no_regression',
        title: '消除回读',
        subtitle: '一行只读一遍，不回头',
        description:
            '句子自动往下推进，读到的当下就尽量读懂，卡住也别倒回。读完 6 句后逐句答理解题，理解率 <60% 自动放慢一档。每句 5/3.5/2.5 秒。',
        icon: Icons.forward_rounded,
        color: AppTheme.flow,
        route: AppRoutes.noRegression,
        scoreUnit: '档',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'span_expand',
        title: '视幅扩大',
        subtitle: '意群成块，一眼一块',
        description:
            '逐字读每行要落十几次，成块读只要 3–4 次。看分块文本，试着一眼抓一整块，再核对是否读对。',
        icon: Icons.view_week_rounded,
        color: AppTheme.chunk,
        route: AppRoutes.spanExpand,
        scoreUnit: '题',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'span_widen',
        title: '视幅外扩',
        subtitle: '八向箭头每秒外闪一层，盯中心 3 分钟',
        description:
            '精英特式视幅训练：盯住中心点不动，八个方向的箭头每秒在最外层闪出一层，最后一层闪出后全部消失重来，用余光覆盖全部箭头。外扩距离可选（近/中/远/超远），一轮 3 分钟自动结算，也可随时手动结束。可选「字符辨认版」：最外层闪出字母，暂停后答数量。',
        icon: Icons.open_in_full_rounded,
        color: AppTheme.spanWiden,
        route: AppRoutes.spanWiden,
        scoreUnit: 's',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'speed_practice',
        title: '速读实战',
        subtitle: '引导块逐块推进，读完整篇短文',
        description:
            '真实短文以引导块逐块推进，块长与速度由当前级别决定。眼睛跟着块走，尽量不默读、不回看。想测正式成绩请用「水平测试」。注意：高速档（L5–L6）仅适用于熟悉材料的略读 / 扫读，精读请主动降档，理解优先于速度。',
        icon: Icons.menu_book_rounded,
        color: AppTheme.speedPractice,
        route: AppRoutes.speedPractice,
        scoreUnit: '字/分',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'level_test',
        title: '水平测试',
        subtitle: '读短文答题，测速度与理解率',
        description:
            '以当前级别速度读完短文后回答 4 道理解题，成绩 = 速度 × 理解率。理解率 ≥60% 计为有效成绩，当前级别累计 3 次有效自动升一级（共 6 级）。高速档（L5–L6）仅适用于熟悉材料的略读，精读请降档，理解优先。',
        icon: Icons.fact_check_rounded,
        color: AppTheme.levelTest,
        route: AppRoutes.levelTest,
        scoreUnit: '字/分',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'anti_sub',
        title: '消除音读',
        subtitle: '跟节拍交替敲击，抑制默读',
        description:
            '跟住圆点脉冲与震动，左右拇指交替敲击两块区域，同时用眼睛扫过闪现的词语、不在心里念。手占住了节奏，默读就被抑制了。共 60 秒。',
        icon: Icons.touch_app_rounded,
        color: AppTheme.antiSub,
        route: AppRoutes.antiSub,
        scoreUnit: '%',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'holistic',
        title: '整体感知',
        subtitle: '图形闪现 0.3 秒，不数直接报数',
        description:
            '一组图形闪现约 0.3 秒，凭整体印象回答数量，不要逐个去数。答对数量逐步增加，从 4 个一路练到 14 个，练的是一眼看一个面的感知力。',
        icon: Icons.grid_view_rounded,
        color: AppTheme.holistic,
        route: AppRoutes.holistic,
        scoreUnit: '%',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
    ],
  ),
  TrainingCategory(
    id: 'focus',
    title: '专注力训练',
    subtitle: '持续 / 调节 / 选择 / 抑制 · 每天 10 分钟',
    icon: Icons.center_focus_strong_rounded,
    color: AppTheme.search,
    exercises: <Exercise>[
      Exercise(
        id: 'breathing',
        title: '呼吸节拍',
        subtitle: '4-7-8，给大脑进入状态的信号',
        description:
            '吸气 4 秒、屏息 7 秒、呼气 8 秒，跟随圆环跑完 4 轮。不用自己数，把节奏交给它。',
        icon: Icons.air_rounded,
        color: AppTheme.breath,
        route: AppRoutes.breathing,
        scoreUnit: '轮',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'pomodoro',
        title: '专注计时',
        subtitle: '番茄钟，一次只做一件事',
        description:
            '默认 25 分钟专注 / 5 分钟休息，可切换短时档。走神了就轻轻拉回来，这个动作本身就是在练。',
        icon: Icons.timer_rounded,
        color: AppTheme.pomodoro,
        route: AppRoutes.pomodoro,
        scoreUnit: '次',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'visual_search',
        title: '视觉搜索',
        subtitle: '在干扰字符里锁定目标',
        description:
            '找出全部目标数字并点掉，练选择性注意——从噪音里挑出重要的。用时越短越好。',
        icon: Icons.search_rounded,
        color: AppTheme.search,
        route: AppRoutes.visualSearch,
        scoreUnit: 's',
        scoreDirection: ScoreDirection.lowerIsBetter,
      ),
      Exercise(
        id: 'stroop',
        title: '色词干扰',
        subtitle: '说字的颜色，别读字的意思',
        description:
            '点下方颜色按钮回答「字是什么颜色」。冲突会拖慢你，练的是抑制自动化反应。30 秒计时。',
        icon: Icons.palette_rounded,
        color: AppTheme.stroop,
        route: AppRoutes.stroop,
        scoreUnit: '题',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
    ],
  ),
  TrainingCategory(
    id: 'instant',
    title: '瞬时记忆训练',
    subtitle: '闪现矩阵 / 广度 / N-back / 组块 · 每日 8–12 分钟',
    icon: Icons.bolt_rounded,
    color: AppTheme.matrix,
    exercises: <Exercise>[
      Exercise(
        id: 'flash_matrix',
        title: '闪现矩阵',
        subtitle: '数字闪一下，只报指定行',
        description:
            'Sperling 部分报告范式：矩阵闪现后按提示输入指定行，练一瞬间的抓拍与精准提取。3×3 / 4×4，0.4/0.2/0.1 秒。',
        icon: Icons.grid_on_rounded,
        color: AppTheme.matrix,
        route: AppRoutes.flashMatrix,
        scoreUnit: '位',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'digit_span',
        title: '数字广度',
        subtitle: '顺背 / 倒背，答对升位',
        description:
            '数字逐个出现，看完还原。答对升一位、答错降一位。倒背才真正调用工作记忆的中央执行。',
        icon: Icons.numbers_rounded,
        color: AppTheme.digit,
        route: AppRoutes.digitSpan,
        scoreUnit: '位',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'nback',
        title: 'N-back',
        subtitle: '判断与前面第 N 个是否相同',
        description:
            '数字 / 位置双模态：数字看数值，位置看 3×3 格子里的高亮点。一轮 20 个刺激，判断是否与前面第 N 个相同。同时练保持、更新与抑制，是工作记忆训练中最常用的范式。',
        icon: Icons.repeat_rounded,
        color: AppTheme.nback,
        route: AppRoutes.nback,
        scoreUnit: '%',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'chunking',
        title: '组块挑战',
        subtitle: '连排 vs 分组，比谁记得多',
        description:
            '同样 12 位数字，连排和每 3 位分组各来一遍。亲手比一比，分组能多记几位——这就是编码策略的威力。',
        icon: Icons.view_column_rounded,
        color: AppTheme.grouping,
        route: AppRoutes.chunking,
        scoreUnit: '位',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
    ],
  ),
  TrainingCategory(
    id: 'memory',
    title: '记忆力训练',
    subtitle: '主动回忆 / 联想 / 宫殿 · 每天 10–15 分钟',
    icon: Icons.psychology_rounded,
    color: AppTheme.recall,
    exercises: <Exercise>[
      Exercise(
        id: 'active_recall',
        title: '主动回忆',
        subtitle: '合上书自测，考一遍才算数',
        description:
            '先记 8 个词，时间到合上自由回忆，输入还能想起的全部。测试效应：考一遍比看五遍记得牢。答不出的先空想 30 秒再看。',
        icon: Icons.quiz_rounded,
        color: AppTheme.recall,
        route: AppRoutes.activeRecall,
        scoreUnit: '个',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'pair_assoc',
        title: '词对联想',
        subtitle: '给词对编夸张画面再取回',
        description:
            '学 5 对词，为每对编一个离谱画面——大象坐沙发比「记沙发」好记十倍。测试时给左词选右词，连做 3 轮。',
        icon: Icons.link_rounded,
        color: AppTheme.pair,
        route: AppRoutes.pairAssoc,
        scoreUnit: '对',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'palace',
        title: '宫殿桩位',
        subtitle: '把清单挂到熟悉的路线上',
        description:
            '5 个桩位按顺序摆放物品，先走一遍路线记住位置，再按桩位取出。练的是「画面挂桩」——清单、顺序、演讲都靠它。',
        icon: Icons.home_rounded,
        color: AppTheme.palace,
        route: AppRoutes.palace,
        scoreUnit: '个',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
    ],
  ),
  TrainingCategory(
    id: 'vision',
    title: '动态视力训练',
    subtitle: '追踪 / 扫视 / 动态辨字 / VOR · 每次 8–12 分钟',
    icon: Icons.visibility_rounded,
    color: AppTheme.smoothPursuit,
    exercises: <Exercise>[
      Exercise(
        id: 'smooth_pursuit',
        title: '平滑追踪',
        subtitle: '头不动，眼睛跟住光点',
        description:
            '头保持不动，只用眼睛跟住光点。直线 / 画圈 / 8 字三种轨迹，慢中快三档。跟得住但略吃力才是有效强度。',
        icon: Icons.rotate_right_rounded,
        color: AppTheme.smoothPursuit,
        route: AppRoutes.smoothPursuit,
        scoreUnit: '圈',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'saccade',
        title: '两点速读',
        subtitle: '左右交替闪现，见目标就命中',
        description:
            '数字左右交替闪现，看到目标数字立刻点「命中」。练落点准、停顿短。30 秒计时，统计命中 / 漏掉 / 误按。高频闪烁可能引起不适，出现眩晕、恶心请立即停止并休息。',
        icon: Icons.swap_horiz_rounded,
        color: AppTheme.saccade,
        route: AppRoutes.saccade,
        scoreUnit: '次',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'dynamic_target',
        title: '动态视标',
        subtitle: '移动中辨清闪现的字',
        description:
            '光点沿折线移动，途中闪现一个字符，看清后输入核对。这是动态视力训练的核心练法之一，短闪现正确率目标 ≥70%。移动中闪字可能引起眼疲劳，出现眩晕、恶心请立即停止并休息。',
        icon: Icons.gps_off_rounded,
        color: AppTheme.dynamicTarget,
        route: AppRoutes.dynamicTarget,
        scoreUnit: '%',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'vor',
        title: 'VOR 节拍',
        subtitle: '头动眼不动，字保持清晰',
        description:
            '眼睛死死盯住中间的字，头按箭头匀速左右摆约 20°，让字保持清晰。节拍 60/90/120 次每分。眩晕立刻停。',
        icon: Icons.front_hand_rounded,
        color: AppTheme.vor,
        route: AppRoutes.vor,
        scoreUnit: 's',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
    ],
  ),
  TrainingCategory(
    id: 'brain',
    title: '脑力训练',
    subtitle: '反应 / 心算 / 转换 / 旋转 · 底层认知能力',
    icon: Icons.psychology_alt_rounded,
    color: AppTheme.math,
    exercises: <Exercise>[
      Exercise(
        id: 'reaction',
        title: '反应时',
        subtitle: '看到信号立刻点击',
        description:
            '屏幕变绿后尽快点击，共 5 轮。抢跑会被判罚并计入准确率，抢跑超过 30% 时成绩不计入最佳。取平均反应时间作为成绩。',
        icon: Icons.bolt_rounded,
        color: AppTheme.reaction,
        route: AppRoutes.reaction,
        scoreUnit: 'ms',
        scoreDirection: ScoreDirection.lowerIsBetter,
      ),
      Exercise(
        id: 'math',
        title: '心算冲刺',
        subtitle: '60 秒答题，练计算速度',
        description:
            '60 秒内尽可能多地答对四则运算题，答对加一分，答错会显示正确答案。正确率低于 70% 时本次成绩不计入最佳，防止乱按刷分。',
        icon: Icons.calculate_rounded,
        color: AppTheme.math,
        route: AppRoutes.math,
        scoreUnit: '题/分',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'tap',
        title: '点速挑战',
        subtitle: '10 秒狂点，练手速',
        description:
            '10 秒内尽可能多地点击按钮，统计总点击次数与每秒点击频率（CPS）。',
        icon: Icons.touch_app_rounded,
        color: AppTheme.tap,
        route: AppRoutes.tap,
        scoreUnit: '次',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'task_switch',
        title: '任务转换',
        subtitle: '规则随机切换，测转换代价',
        description:
            '有时按数字判奇偶，有时按颜色判冷暖。切换后的第一题天然更慢，这个差值就是「转换代价」——看它随练习收窄。共 20 试。',
        icon: Icons.swap_vert_rounded,
        color: AppTheme.switching,
        route: AppRoutes.taskSwitch,
        scoreUnit: '题',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'rotation',
        title: '心理旋转',
        subtitle: '旋转 vs 镜像，只许转不许翻',
        description:
            '两个方格图形，右边可能被旋转过、也可能被镜像过。只靠旋转能重合选「能」。心理旋转是空间能力中可训练性较好的任务之一。共 10 题。',
        icon: Icons.rotate_right_rounded,
        color: AppTheme.rotation,
        route: AppRoutes.rotation,
        scoreUnit: '题',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'finger_seq',
        title: '手指序列挑战',
        subtitle: '按指序敲键，错键标红',
        description:
            '按屏幕给的指序依次按键，一轮 5 串 × 8 键。小指、无名指的表征最难分开，需要专门练。统计准确率与平均用时。',
        icon: Icons.pan_tool_rounded,
        color: AppTheme.fingerSeq,
        route: AppRoutes.fingerSeq,
        scoreUnit: '%',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'alternation',
        title: '双手交替挑战',
        subtitle: '同手 vs 交替，测切换代价',
        description:
            '同手轮全用左手 8 键，交替轮左右手严格交替 8 键。多出来的时间就是「双侧切换代价」——胼胝体整合的效率指标。',
        icon: Icons.swipe_rounded,
        color: AppTheme.alternation,
        route: AppRoutes.alternation,
        scoreUnit: 'ms',
        scoreDirection: ScoreDirection.lowerIsBetter,
      ),
      Exercise(
        id: 'hand_eye',
        title: '追光命中',
        subtitle: '点中移动的靶标，练手眼配合',
        description:
            '靶标在场地里闪现或移动，眼睛先锁定、手指再点中它当前所在位置，才算一次命中。点到空白或干扰靶记误点，超时消失记漏击，一轮 20 靶。与前两套「点固定按钮」的反应训练不同，这里练的是视觉引导下的手部精准定位。定点/直线/折线/圆周/游走五档，连续误点 3 次本轮不计最佳。快速闪烁可能引起眼疲劳，眩晕请立即停止。',
        icon: Icons.track_changes_rounded,
        color: AppTheme.handEye,
        route: AppRoutes.handEye,
        scoreUnit: '次',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
      Exercise(
        id: 'logic',
        title: '线索推理',
        subtitle: '逐条排除，推出符合全部描述的人',
        description:
            '给出若干条线索，逐条排除，选出符合全部描述的人。不限时——推理训练拼的是交叉排除，不是手速。线索常驻显示，一轮 8 题，四档逐步增加对象数、属性数与线索层数。正确率低于 60% 不计最佳。',
        icon: Icons.psychology_rounded,
        color: AppTheme.logic,
        route: AppRoutes.logic,
        scoreUnit: '题',
        scoreDirection: ScoreDirection.higherIsBetter,
      ),
    ],
  ),
];

/// 按 id 找类别（类别页用）。
TrainingCategory? findCategory(String id) {
  for (final TrainingCategory category in trainingCategories) {
    if (category.id == id) return category;
  }
  return null;
}

/// 按 id 找练习（结果页要用）。
Exercise? findExercise(String id) {
  for (final TrainingCategory category in trainingCategories) {
    for (final Exercise exercise in category.exercises) {
      if (exercise.id == id) return exercise;
    }
  }
  return null;
}
