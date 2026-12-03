import 'dart:io';

class LockdownService {
  static final File _file = File('lib/lockdown.txt');
  static final File _aiFile = File('lib/ai-lockdown.txt');

  static bool _enabled = false;
  static bool _aiEnabled = false;

  static bool get enabled => _enabled;
  static bool get aiEnabled => _aiEnabled;

  static Future<void> load() async {
    if (await _file.exists()) {
      final content = await _file.readAsString();
      _enabled = content.trim().toLowerCase() == 'true';
    }

    if (await _aiFile.exists()) {
      final content = await _aiFile.readAsString();
      _aiEnabled = content.trim().toLowerCase() == 'true';
    }
  }

  static Future<void> set(bool enabled) async {
    _enabled = enabled;
    await _file.writeAsString(enabled.toString());
  }

  static Future<void> setAi(bool enabled) async {
    _aiEnabled = enabled;
    await _aiFile.writeAsString(enabled.toString());
  }
}
