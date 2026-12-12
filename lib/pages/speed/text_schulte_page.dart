import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/exercises.dart';
import '../../services/adaptive_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/common.dart';

/// 文字舒尔特：句子拆成词打散在格子里，按句子顺序点出。
/// 练「定向搜索 + 阅读结合」，比数字舒尔特更贴近真实阅读。
class TextSchultePage extends StatefulWidget {
  TextSchultePage({super.key});

  @override
  State<TextSchultePage> createState() => _TextSchultePageState();
}

class _TextSchultePageState extends State<TextSchultePage> {
  static const int _minSize = 3;
  static const int _maxSize = 5;
  // 304 句按主题分 16 组：洗牌袋轮换 + 随机截取片段，降低对文本的熟悉度。
  // 同一句还会随机截取不同片段呈现（见 _reset）。
  static const List<String> _sentences = <String>[
    // 速读方法
    '眼睛跟住引导点不要回跳',
    '视幅越宽一次看到更多字',
    '用余光找词别盯着一个点',
    '成块阅读比逐字快得多',
    '每行扫一遍就把意思读懂',
    '速度来自稳定不是靠用力',
    '减少默读才能突破速度瓶颈',
    '固定点凝视让周边视野放大',
    // 认知与记忆
    '短期记忆一次约装七个组块',
    '睡眠是记忆巩固的关键时段',
    '主动回忆比重复阅读更有效',
    '分散练习胜过考前突击',
    '联想画面让抽象词更好记',
    '遗忘曲线提醒我们要及时复习',
    '双手并用能激活两侧大脑',
    '深呼吸三次注意力立刻集中',
    // 科普常识
    '光从太阳到地球约八分钟',
    '蜂鸟每秒能扇动五十次翅膀',
    '章鱼有三个心脏和蓝色血液',
    '闪电温度可达三万摄氏度',
    '香蕉属于浆果草莓却不是',
    '人体骨骼共有二百零六块',
    '鲨鱼在地球上早于树木出现',
    '一杯咖啡的香气有上千种',
    // 成语典故
    '破釜沉舟讲的是项羽决心',
    '纸上谈兵的赵括只会空谈',
    '卧薪尝胆激励人忍辱负重',
    '画龙点睛让作品瞬间鲜活',
    '塞翁失马焉知非福的智慧',
    '刻舟求剑讽刺不懂变通的人',
    '望梅止渴利用了心理暗示',
    '熟能生巧来自卖油翁的故事',
    // 生活与思维方式
    '先计划再动手省一半时间',
    '把大目标拆成小步骤完成',
    '复述一遍胜过默读十遍',
    '换个角度难题往往变简单',
    '保持桌面整洁头脑更有条理',
    '番茄工作法二十五分钟一轮',
    '记笔记要写下自己的理解',
    '教别人是最快的学习方法',
    // 速读方法
    '眼睛跟住节奏别回跳',
    '一次看清一行不逐字',
    '余光扫过两侧扩大视幅',
    '脑袋放空才能快速吸收',
    '手指引导视线走直线',
    '视线停顿越短读得越快',
    '先看标题再猜段落大意',
    '抓住关键词跳过修饰语',
    '成组识别比单字更快',
    '眼球跳动有固定停顿点',
    '读完一段回想中心意思',
    '默念会拖慢阅读的速度',
    '预读提问带着目标去找',
    '视线保持在行的中间段',
    '每天十分钟比周末突击强',
    '速度提升先要稳住理解',
    // 认知与记忆
    '工作记忆容量十分有限',
    '重复背诵不如主动回想',
    '间隔复习能对抗遗忘',
    '图像比文字更容易记住',
    '情绪强烈的场景记得牢',
    '睡眠帮助大脑整理信息',
    '一次只做一件事更专注',
    '把新知识和旧经验连起来',
    '动手做过的内容记得久',
    '讲给别人听能检验理解',
    '笔记要写下自己的理解',
    '先休息再学习效率更高',
    '注意力的资源非常有限',
    '组块能把零散信息打包',
    '遗忘在学习之后就开始',
    '重点内容放在开头去记',
    // 科普常识
    '光在真空中传播最快',
    '声音需要介质才能传播',
    '彩虹来自阳光的折射',
    '月亮绕着地球不停转动',
    '潮汐跟着月球引力变化',
    '闪电是云层间的放电',
    '地球表面大部分被水覆盖',
    '植物吸收二氧化碳放氧',
    '人体骨骼支撑保护内脏',
    '心脏推动血液流向全身',
    '疫苗帮助身体认识病毒',
    '细菌和病毒并不相同',
    '磁铁同极相斥异极相吸',
    '水在常温下会慢慢蒸发',
    '引力让物体落向地面',
    '恒星靠核聚变发出光热',
    // 成语典故
    '画蛇添足反而弄巧成拙',
    '守株待兔等不到第二只',
    '亡羊补牢还算为时未晚',
    '掩耳盗铃骗不了别人',
    '井底之蛙眼界十分狭窄',
    '对牛弹琴白费一番口舌',
    '滥竽充数迟早会被发现',
    '买椟还珠只看重了外表',
    '郑人买履拘泥于旧规矩',
    '狐假虎威借别人的威风',
    '鹬蚌相争让渔人得利',
    '螳螂捕蝉忘了身后隐患',
    '一鸣惊人积蓄多年力量',
    '退避三舍兑现昔日承诺',
    '完璧归赵保全了和氏璧',
    '卧薪尝胆终能报仇雪耻',
    // 生活与思维
    '先做重要的事再处理杂事',
    '把大目标拆成小步骤',
    '列清单能减轻大脑负担',
    '二十五分钟后休息一会',
    '桌面整洁思路也更清晰',
    '决定之前先停下来三秒',
    '换个角度难题变得简单',
    '复盘一次胜过重复多次',
    '请教别人并不丢脸',
    '定期清理无用的信息',
    '写下想法才看得清楚',
    '环境比意志力更可靠',
    '先完成再追求完美',
    '记录时间才知道花在哪',
    '先听懂再表达自己',
    '把复杂问题拆成两步',
    // 自然生态
    '蚂蚁用气味传递消息',
    '蜘蛛结网等待猎物上门',
    '变色龙会改变皮肤颜色',
    '骆驼能很久不喝水',
    '猫头鹰在夜里视力很好',
    '海豚靠声音判断方向',
    '年轮记录树木的生长',
    '蒲公英借风力传播种子',
    '仙人掌把叶子变成刺',
    '蝌蚪长大以后变成青蛙',
    '蝴蝶一生经历四个阶段',
    '啄木鸟帮树木清除害虫',
    '含羞草被触碰就合拢',
    '向日葵朝着太阳转动',
    '蚯蚓让土壤变得疏松',
    '苔藓喜欢阴湿的环境',
    '蜜蜂跳舞告诉同伴方向',
    '大雁排成人字向南飞',
    '树木在夏天蒸腾水分',
    '鱼类用鳃来呼吸水中氧气',
    '蝙蝠靠回声定位飞行',
    '珊瑚虫分泌石灰质骨骼',
    '草原上的草根扎得很深',
    '寄居蟹背着螺壳移动',
    // 历史文化
    '秦始皇统一了文字度量衡',
    '汉武帝派人出使西域',
    '唐诗在唐代达到高峰',
    '宋代城市生活十分繁荣',
    '郑和曾七次带领船队远航',
    '孔子创立儒家学说',
    '老子主张顺应自然',
    '屈原写下长诗离骚',
    '司马迁写成史家绝唱',
    '曹操父子都擅长写诗',
    '陶渊明喜爱田园生活',
    '李白被后人称作诗仙',
    '杜甫的诗关心民间疾苦',
    '苏轼诗词书画都很出色',
    '曹雪芹写出红楼梦',
    '孙中山推动共和思想',
    '青铜器在商周时期兴盛',
    '甲骨文刻在龟甲兽骨上',
    '丝绸之路连接东西方',
    '科举考试选拔官员',
    '古罗马修建了宽阔道路',
    '文艺复兴重视人的价值',
    '金字塔是古代埃及陵墓',
    '活字印刷提高了复制效率',
    // 地理风貌
    '珠穆朗玛峰是世界最高峰',
    '长江是中国最长的河流',
    '黄河被称作母亲河',
    '青藏高原平均海拔很高',
    '塔克拉玛干是大型沙漠',
    '海南岛四面都被海环绕',
    '云南气候多样物种丰富',
    '桂林山水以喀斯特闻名',
    '黄土高原土层深厚',
    '东北平原土壤十分肥沃',
    '日本位于地震多发地带',
    '尼罗河滋养埃及文明',
    '亚马逊雨林被称为地球之肺',
    '撒哈拉沙漠面积非常广大',
    '阿尔卑斯山横贯欧洲',
    '澳洲大陆有很多独特动物',
    '纬度越高气温通常越低',
    '洋流影响沿海的气候',
    '山脉迎风坡降水更多',
    '河流入海口形成三角洲',
    '岛屿按成因分成好几类',
    '季风带来明显的雨季',
    '地下水藏在岩石缝隙里',
    '等高线能看出地势起伏',
    // 健康养生
    '均衡饮食比进补更重要',
    '足量饮水帮助身体代谢',
    '规律运动增强心肺功能',
    '久坐之后要起身活动',
    '常看远处能缓解眼疲劳',
    '早餐提供上午所需能量',
    '蔬菜水果补充多种维生素',
    '吃得太咸对身体不利',
    '刷牙要照顾每一颗牙',
    '定期体检能早发现问题',
    '晒太阳有助心情变好',
    '深呼吸让身体慢慢放松',
    '生病应该及时去看医生',
    '用药必须听从医生建议',
    '适度休息能恢复精力',
    '坐姿正确能保护脊柱',
    '用眼过度会造成视疲劳',
    '咀嚼充分有助于消化',
    '饭后散步对健康有益',
    '熬夜会降低第二天效率',
    '保持笑容能减轻压力',
    '清淡饮食减少身体负担',
    '伸展动作放松僵硬肌肉',
    '睡眠不足影响判断能力',
    // 科学技术
    '二进制只需要零和一',
    '圆周率的小数位永远算不完',
    '质数只能被一和自身整除',
    '概率帮我们判断可能性',
    '算法是一步步解决问题',
    '互联网把电脑连在一起',
    '卫星导航依靠多颗卫星',
    '机器人按程序完成任务',
    '芯片把电路做得很小',
    '电池把化学能变成电能',
    '太阳能电池板吸收阳光',
    '风力发电依靠叶片转动',
    '火箭把卫星送入太空',
    '望远镜能看到遥远星体',
    '显微镜放大微小物体',
    '人工智能学习大量数据',
    '三维打印逐层堆出模型',
    '二维码存储了网址信息',
    '传感器把信息转成电信号',
    '数据库帮我们整理信息',
    '加密保护信息不被偷看',
    '云计算把计算放到远端',
    '自动驾驶需要识别路况',
    '编程就是用指令描述过程',
    // 学习方法
    '带着问题去听课效果更好',
    '笔记记结论也记为什么',
    '当天复习比隔周复习有效',
    '错题要弄清错在哪里',
    '一题多解训练灵活思维',
    '画张导图理清知识结构',
    '用自己的话复述一遍',
    '同学讨论能发现盲点',
    '设定小目标更容易坚持',
    '固定时间学习形成习惯',
    '先攻难题免得精力用尽',
    '朗读有助于加深印象',
    '把知识讲给家人来听',
    '定期自测比反复看书好',
    '预习让听课更有针对性',
    '目录帮我们建立整体框架',
    // 人际交往
    '认真倾听更容易被信任',
    '记住对方名字是一种礼貌',
    '守时体现对别人的尊重',
    '具体的赞美更有诚意',
    '拒绝时说明真实原因',
    '道歉要及时而且真诚',
    '换位思考能减少争吵',
    '情绪激动时先暂停对话',
    '当面道谢显得更用心',
    '守信用让合作更长久',
    '有边界的关系更舒服',
    '帮助别人也会收获快乐',
    '团队里每个人都有长处',
    '说完要确认对方听懂了',
    '礼貌用语让交流更顺畅',
    '微笑能缓和紧张气氛',
    // 艺术审美
    '音乐能直接影响情绪',
    '绘画用色彩表达情感',
    '书法讲究笔画和结构',
    '舞蹈用身体讲述故事',
    '摄影记录真实的瞬间',
    '建筑兼顾功能和美感',
    '诗歌用凝练的语言抒情',
    '小说靠情节塑造人物',
    '戏剧冲突推动故事发展',
    '电影用镜头切换叙事',
    '雕塑占据真实的空间',
    '陶瓷要经过高温烧制',
    '剪纸是民间传统艺术',
    '刺绣讲究针法的变化',
    '园林讲究移步换景',
    '设计要让形式服务功能',
    // 时间效率
    '早起一小时多出整块时间',
    '待办清单按重要程度排',
    '重要事情放在精力好时',
    '关掉通知减少被打断',
    '同类事情集中起来处理',
    '两分钟能做完就马上做',
    '会议前先写好讨论议程',
    '文件按项目分类来存放',
    '邮件标题写清楚主题',
    '每天留十分钟做复盘',
    '顺手的工具才会经常用',
    '模板能省下重复的劳动',
    '先做最难的那件事',
    '给自己设一个截止时间',
    '定期归档过期的资料',
    '常用物品放在伸手可及',
  ];

  final Random _random = Random();
  int _size = 3;
  String _adaptiveHint = '连续 3 次零失误升档 · 连续 2 次失误≥2 降档';
  late String _sentence;
  late List<String> _cells; // 打散的词（含干扰词）
  late List<String> _target; // 句子拆成的字序列
  int _next = 0;
  int _mistakes = 0;

  /// 洗牌袋：所有句子轮完一圈才重新洗牌，避免连续练习撞到同一句。
  final List<String> _bag = <String>[];

  String _nextSentence() {
    if (_bag.isEmpty) {
      _bag.addAll(_sentences);
      _bag.shuffle(_random);
    }
    return _bag.removeLast();
  }

  Stopwatch? _stopwatch;
  Timer? _ticker;
  Duration _elapsed = Duration.zero;
  bool _running = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _loadAdaptive();
  }

  Future<void> _loadAdaptive() async {
    final int level = await AdaptiveService.loadLevel(
      'text_schulte',
      minLevel: _minSize,
      maxLevel: _maxSize,
    );
    if (!mounted) return;
    setState(() => _size = level);
    _reset();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _reset({int? size}) {
    _ticker?.cancel();
    if (size != null) _size = size;
    // 目标句：每字一格，句子长度随档位增长
    final int wordCount = _size + 3; // 3档6字、4档7字、5档8字
    final List<String> full = _nextSentence().split('');
    // 长句随机截取连续片段（而不是永远取前缀）：
    // 同一句每次练习呈现的字段都不同，进一步降低熟悉感。
    if (full.length > wordCount) {
      final int start = _random.nextInt(full.length - wordCount + 1);
      _target = full.sublist(start, start + wordCount);
    } else {
      _target = full;
    }
    _sentence = _target.join();
    // 干扰词：从其它句子截取汉字补足到 size×size
    final List<String> pool = <String>[];
    for (final String s in _sentences) {
      pool.addAll(s.split(''));
    }
    pool.shuffle(_random);
    _cells = <String>[..._target];
    while (_cells.length < _size * _size) {
      final String fill = pool.removeLast();
      if (!_target.contains(fill)) _cells.add(fill);
    }
    _cells.shuffle(_random);
    setState(() {
      _next = 0;
      _mistakes = 0;
      _elapsed = Duration.zero;
      _running = false;
      _finished = false;
    });
  }

  void _start() {
    _stopwatch = Stopwatch()..start();
    _running = true;
    _ticker = Timer.periodic(const Duration(milliseconds: 50), (Timer timer) {
      if (!mounted) return;
      setState(() => _elapsed = _stopwatch!.elapsed);
    });
    setState(() {});
  }

  void _onCellTap(String word) {
    if (_finished) return;
    if (!_running) _start();
    if (word == _target[_next]) {
      setState(() => _next++);
      if (_next >= _target.length) _complete();
    } else {
      setState(() => _mistakes++);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('下一个应该是「${_target[_next]}」'),
          duration: const Duration(milliseconds: 700),
        ),
      );
    }
  }

  Future<void> _complete() async {
    _stopwatch?.stop();
    _ticker?.cancel();
    final double seconds = (_stopwatch?.elapsed.inMilliseconds ?? 0) / 1000.0;
    setState(() {
      _finished = true;
      _elapsed = _stopwatch?.elapsed ?? Duration.zero;
    });

    final int totalTaps = _target.length + _mistakes;
    final double accuracy =
        totalTaps == 0 ? 100 : _target.length / totalTaps * 100;
    final AdaptiveOutcome outcome = await AdaptiveService.record(
      'text_schulte',
      good: _mistakes == 0 ? true : (_mistakes >= 2 ? false : null),
      minLevel: _minSize,
      maxLevel: _maxSize,
    );
    if (!mounted) return;
    setState(() {
      if (outcome.promoted || outcome.demoted) _size = outcome.level;
      _adaptiveHint = outcome.hint;
    });

    await submitTrainingResult(
      context,
      exerciseId: 'text_schulte',
      score: seconds,
      accuracy: accuracy,
      durationSec: _elapsed.inSeconds,
      title: '文字舒尔特完成',
      scoreText: findExercise('text_schulte')!.formatScore(seconds),
      details: <String>[
        '按序点出 ${_target.length} 字词 · 点错 $_mistakes 次',
        '格子 ${_size}×${_size} · 句子：${_target.join()}',
        outcome.promoted
            ? '自适应：已升到 ${_size}×${_size}'
            : outcome.demoted
                ? '自适应：已降到 ${_size}×${_size}'
                : outcome.hint,
      ],
      onRetry: () => _reset(size: _size),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('文字舒尔特')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            Responsive.horizontalPadding(context),
            8,
            Responsive.horizontalPadding(context),
            28,
          ),
          child: Column(
            children: <Widget>[
              TrainingIntro(
                icon: Icons.text_fields_rounded,
                color: AppTheme.chunk,
                title: '按句子顺序点出格子里的字',
                description:
                    '先看句子，再在下方打散的字格里按顺序逐个点出。眼睛用余光扫描，别逐格盯着找。',
              ),
              const SizedBox(height: 16),
              _buildSizeSelector(),
              const SizedBox(height: 6),
              Text(
                _adaptiveHint,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              // 句子卡
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.tint(AppTheme.chunk),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.chunk.withOpacity(0.4)),
                ),
                child: _running || _finished
                    ? Text.rich(
                        TextSpan(
                          children: _target.asMap().entries.map<InlineSpan>(
                                (MapEntry<int, String> e) => TextSpan(
                                  text: e.value,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: e.key < _next
                                        ? AppTheme.chunk
                                        : AppTheme.textPrimary,
                                    decoration: e.key < _next
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ).toList(),
                        ),
                      )
                    : Text(
                        _sentence,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  _buildStat('用时', '${(_elapsed.inMilliseconds / 1000).toStringAsFixed(1)} s'),
                  _buildStat('下一个', '$_next / ${_target.length}'),
                  _buildStat('点错', '$_mistakes 次'),
                ],
              ),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: _size,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: _cells.map<Widget>(_buildCell).toList(),
              ),
              const SizedBox(height: 18),
              ActionButton(
                label: '重新打乱',
                icon: Icons.shuffle_rounded,
                color: AppTheme.chunk,
                onPressed: () => _reset(size: _size),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSizeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.divider,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: List<int>.generate(
          _maxSize - _minSize + 1,
          (int i) => _minSize + i,
        ).map<Widget>(_buildSizeButton).toList(),
      ),
    );
  }

  Widget _buildSizeButton(int size) {
    final bool selected = _size == size;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (_running) return;
          AdaptiveService.setLevel('text_schulte', size);
          _reset(size: size);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppTheme.chunk : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Center(
            child: Text(
              '$size×$size',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppTheme.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      children: <Widget>[
        Text(label, style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildCell(String word) {
    final bool done = _next > 0 && _target[_next - 1] == word;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onCellTap(word),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            color: done ? AppTheme.tint(AppTheme.chunk) : AppTheme.surface,
            border: Border.all(
              color: done ? AppTheme.chunk : AppTheme.divider,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: Text(
              word,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: done ? AppTheme.chunk : AppTheme.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
