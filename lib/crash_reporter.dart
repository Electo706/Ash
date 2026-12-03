import 'dart:io';

import 'package:ash__dart/token.dart';
import 'package:nyxx/nyxx.dart';

NyxxGateway? _client;
var _handlingCrash = false;

void setCrashReporterClient(NyxxGateway client) {
  _client = client;
}

Future<void> reportCrashAndExit(Object error, StackTrace stackTrace) async {
  if (_handlingCrash) return;
  _handlingCrash = true;
  await _sendCrashNotificationAndExit(error, stackTrace);
}

Future<void> _sendCrashNotificationAndExit(
  Object error,
  StackTrace stackTrace,
) async {
  var crashCount = 'unavailable';
  String? counterError;
  try {
    crashCount = '${await _incrementCrashCount()}';
  } catch (error, stackTrace) {
    counterError = error.toString();
    stderr.writeln('Could not update Ash crash counter: $error');
    stderr.writeln(stackTrace);
  }

  try {
    final client = _client;
    if (client == null) {
      throw StateError('Ash crashed before connecting to Discord.');
    }

    final counterStatus = counterError == null
        ? ''
        : 'Counter update failed: $counterError\n';
    final detail =
        'Ash crash #$crashCount\n'
        '$counterStatus'
        'Error: $error\n\n'
        'Stack trace:\n$stackTrace';
    final content = String.fromCharCodes(detail.runes.take(1900));
    final ownerDm = await client.users.createDm(Snowflake(getOwnerId()));
    await ownerDm.sendMessage(MessageBuilder(content: content));
    stderr.writeln('Sent Ash crash #$crashCount notification to the owner.');
  } catch (reportError, reportStackTrace) {
    stderr.writeln('Could not send Ash crash notification: $reportError');
    stderr.writeln(reportStackTrace);
  }

  exit(1);
}

Future<int> _incrementCrashCount() async {
  final stateDirectory =
      Platform.environment['STATE_DIRECTORY'] ?? '/var/lib/ash';
  final countFile = File('$stateDirectory/crash-count');
  await countFile.parent.create(recursive: true);

  final previousCount = await countFile.exists()
      ? int.parse((await countFile.readAsString()).trim())
      : 0;
  final count = previousCount + 1;
  final temporaryFile = File('${countFile.path}.$pid.tmp');
  await temporaryFile.writeAsString('$count\n', flush: true);
  await temporaryFile.rename(countFile.path);
  return count;
}
