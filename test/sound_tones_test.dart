import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/services/sound_tones.dart';

String _ascii(Uint8List bytes, int offset, int length) {
  final List<int> codes = bytes.sublist(offset, offset + length);
  return String.fromCharCodes(codes);
}

int _u16(Uint8List bytes, int offset) =>
    ByteData.sublistView(bytes).getUint16(offset, Endian.little);

int _u32(Uint8List bytes, int offset) =>
    ByteData.sublistView(bytes).getUint32(offset, Endian.little);

void main() {
  group('音效纯函数', () {
    test('毫秒换算采样帧数，非正数归零', () {
      expect(soundFramesForMs(0), 0);
      expect(soundFramesForMs(-10), 0);
      expect(soundFramesForMs(100), (100 * soundSampleRate / 1000).round());
    });

    test('包络起止均为 0，中段有能量', () {
      const int frames = 220;
      expect(soundEnvelope(frame: 0, frames: frames, decay: 3), 0);
      expect(soundEnvelope(frame: frames, frames: frames, decay: 3), 0);
      final double middle = soundEnvelope(
        frame: frames ~/ 2,
        frames: frames,
        decay: 3,
      );
      expect(middle, greaterThan(0));
      expect(middle, lessThanOrEqualTo(1));
    });

    test('振幅被钳制在 0..1，避免爆音', () {
      final int normal = soundPcmSample(
        phase: pi / 2,
        envelope: 1,
        amplitude: 0.5,
      );
      final int clampedHigh = soundPcmSample(
        phase: pi / 2,
        envelope: 1,
        amplitude: 9,
      );
      final int fullScale = soundPcmSample(
        phase: pi / 2,
        envelope: 1,
        amplitude: 1,
      );
      final int clampedLow = soundPcmSample(
        phase: pi / 2,
        envelope: 1,
        amplitude: -1,
      );
      expect(normal, greaterThan(0));
      expect(clampedHigh, fullScale);
      expect(clampedHigh, lessThanOrEqualTo(32767));
      expect(clampedLow, 0);
    });

    test('生成标准 PCM16 单声道 WAV 头', () {
      final Uint8List wav = buildToneWav(hitSoundNotes);
      expect(_ascii(wav, 0, 4), 'RIFF');
      expect(_ascii(wav, 8, 4), 'WAVE');
      expect(_ascii(wav, 12, 4), 'fmt ');
      expect(_ascii(wav, 36, 4), 'data');
      expect(_u16(wav, 20), 1); // PCM
      expect(_u16(wav, 22), 1); // mono
      expect(_u32(wav, 24), soundSampleRate);
      expect(_u16(wav, 34), 16);
      expect(_u32(wav, 4), wav.length - 8);

      final int expectedFrames = hitSoundNotes.fold<int>(
        0,
        (int sum, SoundNote note) => sum + soundFramesForMs(note.durationMs),
      );
      expect(_u32(wav, 40), expectedFrames * soundBytesPerSample);
      expect(wav.length, 44 + expectedFrames * soundBytesPerSample);
    });

    test('三种反馈音各有独立波形，完成音最长', () {
      final Uint8List hit = buildToneWav(hitSoundNotes);
      final Uint8List miss = buildToneWav(missSoundNotes);
      final Uint8List finish = buildToneWav(finishSoundNotes);
      expect(hit, isNot(equals(miss)));
      expect(miss, isNot(equals(finish)));
      expect(finish.length, greaterThan(hit.length));
    });
  });
}
