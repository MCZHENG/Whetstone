import 'package:flutter/material.dart';

import 'data/exercises.dart';
import 'pages/about_efficacy_page.dart';
import 'pages/assessment_page.dart';
import 'pages/brain/alternation_page.dart';
import 'pages/brain/finger_seq_page.dart';
import 'pages/brain/hand_eye_page.dart';
import 'pages/brain/logic_page.dart';
import 'pages/brain/math_page.dart';
import 'pages/brain/reaction_page.dart';
import 'pages/brain/rotation_page.dart';
import 'pages/brain/tap_page.dart';
import 'pages/brain/task_switch_page.dart';
import 'pages/category_page.dart';
import 'pages/focus/breathing_page.dart';
import 'pages/focus/pomodoro_page.dart';
import 'pages/focus/stroop_page.dart';
import 'pages/focus/visual_search_page.dart';
import 'pages/home_page.dart';
import 'pages/memory/active_recall_page.dart';
import 'pages/memory/chunking_page.dart';
import 'pages/memory/digit_span_page.dart';
import 'pages/memory/flash_matrix_page.dart';
import 'pages/memory/nback_page.dart';
import 'pages/memory/pair_assoc_page.dart';
import 'pages/memory/palace_page.dart';
import 'pages/speed/anti_sub_page.dart';
import 'pages/speed/comprehension_test_page.dart';
import 'pages/speed/eye_tracking_page.dart';
import 'pages/speed/holistic_page.dart';
import 'pages/speed/fixed_gaze_page.dart';
import 'pages/speed/no_regression_page.dart';
import 'pages/speed/schulte_page.dart';
import 'pages/speed/speed_practice_page.dart';
import 'pages/speed/span_expand_page.dart';
import 'pages/speed/span_flash_page.dart';
import 'pages/speed/span_widen_page.dart';
import 'pages/speed/text_schulte_page.dart';
import 'pages/stats_page.dart';
import 'pages/vision/dynamic_target_page.dart';
import 'pages/vision/saccade_page.dart';
import 'pages/vision/smooth_pursuit_page.dart';
import 'pages/vision/vor_page.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

class WhetstoneApp extends StatefulWidget {
  const WhetstoneApp({super.key});

  @override
  State<WhetstoneApp> createState() => _WhetstoneAppState();
}

class _WhetstoneAppState extends State<WhetstoneApp> {
  @override
  void initState() {
    super.initState();
    AppTheme.darkNotifier.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    AppTheme.darkNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '砺石 · 能力训练',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode:
          AppTheme.darkMode ? ThemeMode.dark : ThemeMode.light,
      initialRoute: AppRoutes.home,
      routes: <String, WidgetBuilder>{
        AppRoutes.home: (BuildContext context) => HomePage(),
        AppRoutes.stats: (BuildContext context) => StatsPage(),
        AppRoutes.assessment: (BuildContext context) =>
          TrainingExitGuard(child: AssessmentPage()),
        AppRoutes.aboutEfficacy: (BuildContext context) =>
            const AboutEfficacyPage(),
        AppRoutes.category: (BuildContext context) {
          final Object? args = ModalRoute.of(context)?.settings.arguments;
          final String categoryId = args is String ? args : 'speed';
          return CategoryPage(categoryId: categoryId);
        },
        // 速读训练
        AppRoutes.eyeTracking: (BuildContext context) =>
          TrainingExitGuard(child: EyeTrackingPage()),
        AppRoutes.fixedGaze: (BuildContext context) =>
          TrainingExitGuard(child: FixedGazePage()),
        AppRoutes.schulte: (BuildContext context) =>
          TrainingExitGuard(child: SchultePage()),
        AppRoutes.textSchulte: (BuildContext context) =>
          TrainingExitGuard(child: TextSchultePage()),
        AppRoutes.spanFlash: (BuildContext context) =>
          TrainingExitGuard(child: SpanFlashPage()),
        AppRoutes.noRegression: (BuildContext context) =>
          TrainingExitGuard(child: NoRegressionPage()),
        AppRoutes.spanExpand: (BuildContext context) =>
          TrainingExitGuard(child: SpanExpandPage()),
        AppRoutes.spanWiden: (BuildContext context) =>
          TrainingExitGuard(child: SpanWidenPage()),
        AppRoutes.speedPractice: (BuildContext context) =>
          TrainingExitGuard(child: SpeedPracticePage()),
        AppRoutes.levelTest: (BuildContext context) =>
          TrainingExitGuard(child: ComprehensionTestPage()),
        AppRoutes.antiSub: (BuildContext context) =>
          TrainingExitGuard(child: AntiSubPage()),
        AppRoutes.holistic: (BuildContext context) =>
          TrainingExitGuard(child: HolisticPage()),
        // 专注力训练
        AppRoutes.breathing: (BuildContext context) =>
          TrainingExitGuard(child: BreathingPage()),
        AppRoutes.pomodoro: (BuildContext context) =>
          TrainingExitGuard(child: PomodoroPage()),
        AppRoutes.visualSearch: (BuildContext context) =>
          TrainingExitGuard(child: VisualSearchPage()),
        AppRoutes.stroop: (BuildContext context) =>
          TrainingExitGuard(child: StroopPage()),
        // 瞬时记忆训练
        AppRoutes.flashMatrix: (BuildContext context) =>
          TrainingExitGuard(child: FlashMatrixPage()),
        AppRoutes.digitSpan: (BuildContext context) =>
          TrainingExitGuard(child: DigitSpanPage()),
        AppRoutes.nback: (BuildContext context) =>
          TrainingExitGuard(child: NbackPage()),
        AppRoutes.chunking: (BuildContext context) =>
          TrainingExitGuard(child: ChunkingPage()),
        // 记忆力训练
        AppRoutes.activeRecall: (BuildContext context) =>
          TrainingExitGuard(child: ActiveRecallPage()),
        AppRoutes.pairAssoc: (BuildContext context) =>
          TrainingExitGuard(child: PairAssocPage()),
        AppRoutes.palace: (BuildContext context) =>
          TrainingExitGuard(child: PalacePage()),
        // 动态视力训练
        AppRoutes.smoothPursuit: (BuildContext context) =>
          TrainingExitGuard(child: SmoothPursuitPage()),
        AppRoutes.saccade: (BuildContext context) =>
          TrainingExitGuard(child: SaccadePage()),
        AppRoutes.dynamicTarget: (BuildContext context) =>
          TrainingExitGuard(child: DynamicTargetPage()),
        AppRoutes.vor: (BuildContext context) =>
          TrainingExitGuard(child: VorPage()),
        // 脑力训练
        AppRoutes.reaction: (BuildContext context) =>
          TrainingExitGuard(child: ReactionPage()),
        AppRoutes.math: (BuildContext context) =>
          TrainingExitGuard(child: MathPage()),
        AppRoutes.tap: (BuildContext context) =>
          TrainingExitGuard(child: TapPage()),
        AppRoutes.taskSwitch: (BuildContext context) =>
          TrainingExitGuard(child: TaskSwitchPage()),
        AppRoutes.rotation: (BuildContext context) =>
          TrainingExitGuard(child: RotationPage()),
        AppRoutes.fingerSeq: (BuildContext context) =>
          TrainingExitGuard(child: FingerSeqPage()),
        AppRoutes.alternation: (BuildContext context) =>
          TrainingExitGuard(child: AlternationPage()),
        AppRoutes.handEye: (BuildContext context) =>
          TrainingExitGuard(child: HandEyePage()),
        AppRoutes.logic: (BuildContext context) =>
          TrainingExitGuard(child: LogicPage()),
      },
    );
  }
}
