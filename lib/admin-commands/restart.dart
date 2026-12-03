import 'dart:io';

import 'package:ash__dart/token.dart';
import 'package:nyxx/nyxx.dart';
import 'package:nyxx_commands/nyxx_commands.dart';

final restart = ChatCommand('restart', 'Restart the Ash service', (
  ChatContext context,
) async {
  if (context.user.id != Snowflake(getOwnerId())) {
    await context.respond(
      MessageBuilder(content: 'You\'re not my twin, gng ✌️🥀 '),
    );
    return;
  }

  await context.respond(MessageBuilder(content: 'Restarting Ash...'));

  final result = await Process.run('sudo', [
    '-n',
    '/usr/bin/systemctl',
    'restart',
    'ash.service',
  ]);

  if (result.exitCode != 0) {
    final output = [result.stdout, result.stderr]
        .map((text) => text.toString().trim())
        .where((text) => text.isNotEmpty)
        .join('\n');
    stderr.writeln('Ash restart failed: $output');
    await context.respond(
      MessageBuilder(content: 'Ash could not be restarted. Check server logs.'),
    );
  }
});
