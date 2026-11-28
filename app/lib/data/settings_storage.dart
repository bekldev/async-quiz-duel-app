import 'package:shared_preferences/shared_preferences.dart';

/// Small user preferences kept on the device.
class SettingsStorage {
  SettingsStorage([SharedPreferencesAsync? prefs]) : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;
  static const _languageKey = 'language';

  /// Language code chosen in the settings, null to follow the device language.
  Future<String?> language() => _prefs.getString(_languageKey);

  Future<void> setLanguage(String? code) =>
      code == null ? _prefs.remove(_languageKey) : _prefs.setString(_languageKey, code);
}
