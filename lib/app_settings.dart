import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    this.volume = 100,
    this.soundEnabled = true,
    this.joystickOnRight = false,
  });

  static const volumeKey = 'settings_volume';
  static const soundEnabledKey = 'settings_sound_enabled';
  static const joystickOnRightKey = 'settings_joystick_on_right';

  final int volume;
  final bool soundEnabled;
  final bool joystickOnRight;

  factory AppSettings.load(SharedPreferences preferences) {
    return AppSettings(
      volume: (preferences.getInt(volumeKey) ?? 100).clamp(0, 100),
      soundEnabled: preferences.getBool(soundEnabledKey) ?? true,
      joystickOnRight: preferences.getBool(joystickOnRightKey) ?? false,
    );
  }

  AppSettings copyWith({int? volume, bool? soundEnabled, bool? joystickOnRight}) {
    return AppSettings(
      volume: volume ?? this.volume,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      joystickOnRight: joystickOnRight ?? this.joystickOnRight,
    );
  }
}
