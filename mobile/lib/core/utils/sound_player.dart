import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../constants/app_sounds.dart';

// ── Abstract interface (allows test doubles) ──────────────────────────────────

abstract class SoundPlayerBase {
  Future<void> playTaskInProgress();
  Future<void> playTaskDone();
  Future<void> playTaskArchived();
}

// ── Production implementation ─────────────────────────────────────────────────

class SoundPlayer implements SoundPlayerBase {
  SoundPlayer._();
  static final SoundPlayer instance = SoundPlayer._();

  final AudioPlayer _player = AudioPlayer();

  @override
  Future<void> playTaskInProgress() => _play(AppSounds.taskInProgress);
  @override
  Future<void> playTaskDone() => _play(AppSounds.taskDone);
  @override
  Future<void> playTaskArchived() => _play(AppSounds.taskArchived);

  Future<void> _play(String assetPath) async {
    try {
      await _player.setAsset(assetPath);
      await _player.play();
    } catch (_) {
      // Non-critical — silently fail if audio unavailable
    }
  }

  void dispose() => _player.dispose();
}

// ── Riverpod provider (override in tests with a no-op) ────────────────────────

final soundPlayerProvider = Provider<SoundPlayerBase>(
  (_) => SoundPlayer.instance,
);
