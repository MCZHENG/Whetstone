import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sound_tones.dart';

/// 训练反馈音类型：命中 / 失误 / 一轮完成。
enum SoundKind { hit, miss, finish }

/// 全局音效服务。
///
/// 设计要点：
/// - 音效用 Dart 合成 WAV 字节，不打包 mp3/wav 资源，APK 体积几乎不增；
/// - 单个 AudioPlayer 复用，命中连发时后音覆盖前音，符合反馈直觉；
/// - 任何平台/插件异常都静默吞掉，音效失败绝不影响训练流程；
/// - 开关持久化，首页工具区与训练页右上角都能切换。
class SoundService {
  SoundService._();

  static const String _prefKey = 'sound_enabled';

  /// 当前是否开启音效。UI 读 [enabledNotifier] 以自动刷新。
  static bool enabled = true;
  static final ValueNotifier<bool> enabledNotifier = ValueNotifier<bool>(true);

  static AudioPlayer? _player;

  static final Map<SoundKind, Uint8List> _wavCache =
      <SoundKind, Uint8List>{
    SoundKind.hit: buildToneWav(hitSoundNotes),
    SoundKind.miss: buildToneWav(missSoundNotes),
    SoundKind.finish: buildToneWav(finishSoundNotes),
  };

  /// 启动时恢复上次选择。
  static Future<void> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      enabled = prefs.getBool(_prefKey) ?? true;
      enabledNotifier.value = enabled;
    } on Object {
      // 读不到偏好就保持默认开启。
    }
  }

  /// 切换开关并持久化；开启时播一声短提示作为确认。
  static Future<void> setEnabled(bool value) async {
    enabled = value;
    enabledNotifier.value = value;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, value);
    } on Object {
      // 持久化失败不影响本次会话。
    }
    if (value) unawaited(play(SoundKind.hit));
  }

  /// 播放一种反馈音。关闭或未初始化平台时静默返回。
  static Future<void> play(SoundKind kind) async {
    if (!enabled) return;
    try {
      final AudioPlayer player = _player ??= AudioPlayer();
      final Uint8List bytes = _wavCache[kind] ?? buildToneWav(hitSoundNotes);
      await player.play(
        BytesSource(bytes, mimeType: 'audio/wav'),
        volume: kind == SoundKind.miss ? 0.6 : 0.85,
      );
    } on Object {
      // 音效是锦上添花，绝不能打断训练。
    }
  }
}
