import 'package:audioplayers/audioplayers.dart';

/// Plays the coin sound when a pick is won. Swappable so tests and silent
/// builds can use [SilentWinSound] instead of real audio.
abstract class WinSound {
  /// The sound the app plays. Tests replace it with [SilentWinSound].
  static WinSound instance = AudioWinSound();

  Future<void> play();
}

/// Plays assets/sounds/coins.wav. A sound that fails to play is skipped: the
/// win still shows on screen, so nothing is lost.
class AudioWinSound implements WinSound {
  AudioPlayer? _player;

  @override
  Future<void> play() async {
    try {
      final player = _player ??= AudioPlayer();
      await player.stop();
      await player.play(AssetSource('sounds/coins.wav'));
    } on Object catch (_) {
      // No audio on this device or in this build; the animation still plays.
    }
  }
}

/// Plays nothing, and counts how often it was asked to, for tests.
class SilentWinSound implements WinSound {
  int plays = 0;

  @override
  Future<void> play() async => plays++;
}
