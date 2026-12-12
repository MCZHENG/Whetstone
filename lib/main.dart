import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'services/sound_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 恢复上次选择的主题与音效开关。
  await AppTheme.loadThemeMode();
  await SoundService.load();
  runApp(WhetstoneApp());

  // 手机锁竖屏避免点击目标错位；平板（最短边 >= 600dp）允许横竖屏。
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  final double shortestSide =
      min(view.physicalSize.width, view.physicalSize.height) /
      view.devicePixelRatio;

  if (shortestSide >= 600) {
    SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  } else {
    SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  runApp(WhetstoneApp());
}
