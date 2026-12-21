import 'package:flutter/services.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

/// Plays the short tap sounds with low latency and gives a light haptic.
/// Sounds are loaded once at startup. If loading fails, the app keeps
/// working silently (haptics still work).
class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  // One click file per note, pitched by size: bigger note = lower pitch.
  static const List<int> _noteValues = [1000, 500, 200, 100, 50, 20, 10, 5, 2, 1];

  final Map<int, AudioSource> _notes = {};
  AudioSource? _category;
  AudioSource? _save;
  bool _ready = false;

  Future<void> init() async {
    try {
      final so = SoLoud.instance;
      await so.init();
      for (final v in _noteValues) {
        _notes[v] = await so.loadAsset('assets/sounds/click_$v.wav');
      }
      _category = await so.loadAsset('assets/sounds/category.wav');
      _save = await so.loadAsset('assets/sounds/save.wav');
      _ready = true;
    } catch (_) {
      _ready = false; // run silently
    }
  }

  void _play(AudioSource? source) {
    if (!_ready || source == null) return;
    SoLoud.instance.play(source); // not awaited: never block the tap
  }

  /// A note tap: click plus a light haptic.
  /// The haptic happens even when sound is off.
  void playNote(int value, {required bool enabled}) {
    HapticFeedback.lightImpact();
    if (enabled) _play(_notes[value]);
  }

  void playCategory({required bool enabled}) {
    HapticFeedback.selectionClick();
    if (enabled) _play(_category);
  }

  void playSave({required bool enabled}) {
    HapticFeedback.mediumImpact();
    if (enabled) _play(_save);
  }
}