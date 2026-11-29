import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SoundService {
  SoundService._();

  static final SoundService instance = SoundService._();

  AudioPlayer? _player;

  Future<bool> playFocusChime() async {
    try {
      _player ??= AudioPlayer();
      await _player!.stop();
      await _player!.setVolume(0.8);
      await _player!.play(AssetSource('audio/foxio_chime.wav'));
      return true;
    } catch (_) {
      // Aman diabaikan di environment headless test atau browser yang memblokir audio
      return false;
    }
  }
}

final soundServiceProvider = Provider<SoundService>((ref) {
  return SoundService.instance;
});
