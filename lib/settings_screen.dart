import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.preferences,
    required this.settings,
    required this.onChanged,
    super.key,
  });

  final SharedPreferences preferences;
  final AppSettings settings;
  final ValueChanged<AppSettings> onChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AppSettings _settings = widget.settings;
  bool _saving = false;

  Future<void> _save(
    Future<bool> Function() write,
    AppSettings settings,
  ) async {
    setState(() => _saving = true);
    try {
      if (!await write()) {
        throw StateError('The setting could not be saved.');
      }
      if (!mounted) return;
      setState(() => _settings = settings);
      widget.onChanged(settings);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'settings',
          context: ErrorDescription('while saving a setting'),
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save setting. Please retry.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: const Color(0xFF101A18),
        appBar: AppBar(title: const Text('SETTINGS')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  ListTile(
                    title: const Text('Sound volume'),
                    subtitle: const Text('Adjusts gameplay sound effects'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Decrease volume',
                          onPressed: _saving || _settings.volume == 0
                              ? null
                              : () {
                                  final volume = (_settings.volume - 10).clamp(
                                    0,
                                    100,
                                  );
                                  _save(
                                    () => widget.preferences.setInt(
                                      AppSettings.volumeKey,
                                      volume,
                                    ),
                                    _settings.copyWith(volume: volume),
                                  );
                                },
                          icon: const Icon(Icons.remove),
                        ),
                        Text('${_settings.volume}%'),
                        IconButton(
                          tooltip: 'Increase volume',
                          onPressed: _saving || _settings.volume == 100
                              ? null
                              : () {
                                  final volume = (_settings.volume + 10).clamp(
                                    0,
                                    100,
                                  );
                                  _save(
                                    () => widget.preferences.setInt(
                                      AppSettings.volumeKey,
                                      volume,
                                    ),
                                    _settings.copyWith(volume: volume),
                                  );
                                },
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Sound effects'),
                    subtitle: const Text('Enable gameplay sounds'),
                    value: _settings.soundEnabled,
                    onChanged: _saving
                        ? null
                        : (enabled) => _save(
                            () => widget.preferences.setBool(
                              AppSettings.soundEnabledKey,
                              enabled,
                            ),
                            _settings.copyWith(soundEnabled: enabled),
                          ),
                  ),
                  SwitchListTile(
                    title: const Text('Right-side joystick'),
                    subtitle: const Text('Move the touch joystick to the right'),
                    value: _settings.joystickOnRight,
                    onChanged: _saving
                        ? null
                        : (onRight) => _save(
                            () => widget.preferences.setBool(
                              AppSettings.joystickOnRightKey,
                              onRight,
                            ),
                            _settings.copyWith(joystickOnRight: onRight),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
