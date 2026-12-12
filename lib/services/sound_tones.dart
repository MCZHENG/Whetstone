import 'dart:math' as math;
import 'dart:typed_data';

/// 短音效采样率：22.05kHz 足够表现提示音，生成的 WAV 体积也小。
const int soundSampleRate = 22050;
const int soundBytesPerSample = 2;

/// 一个音符。所有字段都是纯数据，便于单测与复现。
class SoundNote {
  const SoundNote(
    this.frequencyHz,
    this.durationMs,
    this.amplitude, [
    this.decay = 3.0,
  ]);

  final double frequencyHz;
  final int durationMs;
  final double amplitude;
  final double decay;
}

/// 命中：短促上扬的双音「叮」，亮但不刺耳。
const List<SoundNote> hitSoundNotes = <SoundNote>[
  SoundNote(880, 55, 0.30, 3.2),
  SoundNote(1318.5, 95, 0.24, 3.6),
];

/// 失误：低沉短音「咚」，音量刻意压低，避免连续误点时烦躁。
const List<SoundNote> missSoundNotes = <SoundNote>[
  SoundNote(196, 90, 0.18, 2.2),
  SoundNote(147, 140, 0.14, 2.6),
];

/// 完成：三音上行小提示，用于所有训练的统一结果页。
const List<SoundNote> finishSoundNotes = <SoundNote>[
  SoundNote(659.25, 80, 0.20, 3.0),
  SoundNote(880, 80, 0.20, 3.0),
  SoundNote(1174.66, 160, 0.18, 3.2),
];

/// 毫秒转采样帧数。非正数按 0 处理。
int soundFramesForMs(int ms) {
  if (ms <= 0) return 0;
  return (ms * soundSampleRate / 1000).round();
}

/// 音符包络：极短 attack 防爆音，指数衰减 + 尾部淡出避免咔哒声。
double soundEnvelope({
  required int frame,
  required int frames,
  required double decay,
  double attackMs = 4,
}) {
  if (frames <= 0 || frame < 0 || frame >= frames) return 0;
  final double attackFrames = math.max(1.0, attackMs * soundSampleRate / 1000);
  final double attack = (frame / attackFrames).clamp(0.0, 1.0);
  final double tail = ((frames - frame) / frames * 12).clamp(0.0, 1.0);
  return attack * math.exp(-decay * frame / frames) * tail;
}

/// 基频 + 少量二次谐波，生成单个 16bit PCM 采样。
int soundPcmSample({
  required double phase,
  required double envelope,
  required double amplitude,
}) {
  final double amp = amplitude < 0 ? 0 : (amplitude > 1 ? 1 : amplitude);
  final double wave = math.sin(phase) * 0.82 + math.sin(2 * phase) * 0.18;
  final double value = wave * envelope * amp * 32767;
  return value.round().clamp(-32768, 32767);
}

/// 把一组音符合成为单声道 16bit PCM WAV 字节。
/// 不依赖任何音频资源文件，避免 APK 体积增加。
Uint8List buildToneWav(List<SoundNote> notes) {
  final int totalFrames = notes.fold<int>(
    0,
    (int sum, SoundNote note) => sum + soundFramesForMs(note.durationMs),
  );
  final Uint8List pcm = Uint8List(totalFrames * soundBytesPerSample);
  int offset = 0;
  for (final SoundNote note in notes) {
    final int frames = soundFramesForMs(note.durationMs);
    final double step = 2 * math.pi * note.frequencyHz / soundSampleRate;
    double phase = 0;
    for (int i = 0; i < frames; i++) {
      final double envelope = soundEnvelope(
        frame: i,
        frames: frames,
        decay: note.decay,
      );
      final int sample = soundPcmSample(
        phase: phase,
        envelope: envelope,
        amplitude: note.amplitude,
      );
      pcm[offset] = sample & 0xFF;
      pcm[offset + 1] = (sample >> 8) & 0xFF;
      offset += soundBytesPerSample;
      phase += step;
    }
  }
  return _wrapPcmInWav(pcm);
}

Uint8List _wrapPcmInWav(Uint8List pcm) {
  final int total = 44 + pcm.lengthInBytes;
  final Uint8List wav = Uint8List(total);
  final ByteData view = ByteData.view(wav.buffer);

  void putAscii(int offset, String text) {
    for (int i = 0; i < text.length; i++) {
      view.setUint8(offset + i, text.codeUnitAt(i));
    }
  }

  putAscii(0, 'RIFF');
  view.setUint32(4, total - 8, Endian.little);
  putAscii(8, 'WAVE');
  putAscii(12, 'fmt ');
  view.setUint32(16, 16, Endian.little);
  view.setUint16(20, 1, Endian.little); // PCM
  view.setUint16(22, 1, Endian.little); // mono
  view.setUint32(24, soundSampleRate, Endian.little);
  view.setUint32(28, soundSampleRate * soundBytesPerSample, Endian.little);
  view.setUint16(32, soundBytesPerSample, Endian.little);
  view.setUint16(34, 16, Endian.little);
  putAscii(36, 'data');
  view.setUint32(40, pcm.lengthInBytes, Endian.little);
  wav.setRange(44, 44 + pcm.lengthInBytes, pcm);
  return wav;
}
