import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/responsive.dart';

/// 效果说明页：主动披露训练效果的证据边界，诚实口径。
/// 结论：受训任务进步有充分证据；近迁移有支持但效应小；
/// 远迁移（提升智力 / 学业 / 工作）在学界有争议，本 APP 不作承诺。
class AboutEfficacyPage extends StatelessWidget {
  const AboutEfficacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('效果说明')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            Responsive.horizontalPadding(context),
            16,
            Responsive.horizontalPadding(context),
            32,
          ),
          child: Responsive.wrap(
            context,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildHero(),
                const SizedBox(height: 20),
                _buildSection(
                  icon: Icons.check_circle_rounded,
                  color: AppTheme.tap,
                  title: '有充分证据的部分',
                  body:
                      '「练什么，就擅长什么」。坚持某一项练习，你在这一项上的表现会提升——'
                      '比如舒尔特方格越练越快、N-back 越练越准。这是脑训练最扎实、最可靠的结论。',
                ),
                _buildSection(
                  icon: Icons.swap_horiz_rounded,
                  color: AppTheme.search,
                  title: '有帮助但效应较小的部分',
                  body:
                      '「近迁移」：练过的任务与没练过但很相似的任务之间，会有一定转移。'
                      '研究显示这类转移确实存在，但效应量偏小。所以本 APP 的训练尽量贴近真实阅读与日常场景，'
                      '让「相似」程度更高一些。',
                ),
                _buildSection(
                  icon: Icons.help_outline_rounded,
                  color: AppTheme.math,
                  title: '仍有争议的部分',
                  body:
                      '「远迁移」：通过这些练习提升整体智力、学业成绩或工作表现，'
                      '在学界尚无一致结论——部分研究在严格控制对照组后发现效果接近零。'
                      '因此我们不承诺「变聪明」「提高智商」，也不把训练效果说成万能。',
                ),
                _buildSection(
                  icon: Icons.health_and_safety_outlined,
                  color: AppTheme.reaction,
                  title: '明确的边界',
                  body:
                      '本 APP 是能力训练工具，不是医疗或健康干预手段。'
                      '不涉及任何疾病预防、治疗、抗衰老或注意力障碍相关的功效宣称。'
                      '如有相关需求，请咨询专业医师。',
                ),
                _buildSection(
                  icon: Icons.layers_rounded,
                  color: AppTheme.holistic,
                  title: '两层训练，别混为一谈',
                  body:
                      'APP 里的练习分两层：\n'
                      '① 感觉/眼动层——速读、视幅、眼动追踪、动态视力等，练的是视觉加工与眼动控制，'
                      '成绩提升主要体现在「看得更快更准」；\n'
                      '② 执行功能层——N-back、Stroop、任务切换、心算、手眼协调等，练的是注意控制、'
                      '工作记忆与抑制切换。\n'
                      '两层都值得练，但「速读变快」不等于「工作记忆变强」。追光命中属于视觉-运动整合，'
                      '不是工作记忆训练。把每项的标签看清楚，期望才不会错位。',
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.tint(AppTheme.primary),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '我们的态度',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '把每一项练什么、怎么算成绩讲清楚，'
                        '用「有效成绩」把速度和准确率一起记下来，'
                        '让你看得见自己的进步——这比任何夸大的承诺都可靠。',
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.6,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  '参考：Jaeggi 2008；Au 2015；Melby-Lervåg 2016；Soveri 2017 等公开研究。'
                  '本页为科普性说明，不构成任何效果承诺。',
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[AppTheme.primary, AppTheme.holistic],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.balance_rounded, color: Colors.white, size: 34),
          const SizedBox(height: 12),
          const Text(
            '训练效果，实话实说',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '了解脑训练能做到什么、不能做到什么，比盲目相信更有效。',
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required IconData icon,
    required Color color,
    required String title,
    required String body,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.divider),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    body,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
