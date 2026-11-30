import 'package:audioplayers/audioplayers.dart';

class SoundService {
  static final SoundService instance = SoundService._();
  SoundService._();

  final AudioPlayer _player = AudioPlayer();
  bool enabled = true;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    // Pre-warm the audio player
    try {
      await _player.setVolume(1.0);
    } catch (_) {}
  }

  Future<void> _play(String file) async {
    if (!enabled) return;
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/$file'));
    } catch (_) {}
  }

  Future<void> playDiceRoll() => _play('dice_roll.wav');
  Future<void> playTokenMove() => _play('token_move.wav');
  Future<void> playTokenKill() => _play('token_kill.wav');
  Future<void> playWin() => _play('win.wav');
}
