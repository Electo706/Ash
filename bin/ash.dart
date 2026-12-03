import 'dart:async';
import 'dart:io';

import 'package:ash__dart/token.dart';
import 'package:ash__dart/commands/gifs.dart';
import 'package:ash__dart/commands/ping.dart';
import 'package:ash__dart/commands/todo.dart';
import 'package:ash__dart/admin-commands/prefix.dart';
import 'package:ash__dart/admin-commands/shutdown.dart';
import 'package:ash__dart/admin-commands/restart.dart';
import 'package:ash__dart/admin-commands/ai-lockdown.dart';
import 'package:ash__dart/admin-commands/delete.dart';
import 'package:ash__dart/admin-commands/crash-test.dart';
import 'package:ash__dart/admin-commands/update.dart';
import 'package:ash__dart/crash_reporter.dart';
import 'package:ash__dart/commands/status.dart';
import 'package:ash__dart/commands/ai.dart';
import 'package:ash__dart/commands/lookup.dart';
import 'package:ash__dart/lockdown_service.dart';
import 'package:ash__dart/admin-commands/lockdown.dart';
import 'package:ash__dart/response_cooldown.dart';

import 'package:nyxx/nyxx.dart';
import 'package:nyxx_commands/nyxx_commands.dart';

void main() {
  runZonedGuarded<Future<void>>(_runBot, _handleCrash);
}

Future<void> _runBot() async {
  await LockdownService.load();
  Snowflake Fred = Snowflake(974297735559806986);
  final ownerId = Snowflake(getOwnerId());
  File prefixFile = File('lib/prefix.txt');

  final commands = CommandsPlugin(
    prefix: ((_) async {
      // Reads the updated content from disk on every command check
      final content = await prefixFile.readAsString();
      return content.trim();
    }),
  );

  commands.check(
    Check((context) {
      if (!LockdownService.enabled) return true;

      return context.user.id == ownerId;
    }, name: 'Lockdown'),
  );
  commands.check(
    Check(
      (context) =>
          context.user.id == ownerId ||
          ResponseCooldown.tryAccept(context.user.id.toString()),
      name: 'ResponseCooldown',
    ),
  );
  commands.addCommand(ping);
  commands.addCommand(albuquerquenewmexico);
  commands.addCommand(prefix);
  //  commands.addCommand(scoreboard);
  commands.addCommand(kys);
  commands.addCommand(restart);
  commands.addCommand(aiLockdown);
  commands.addCommand(deleteMessage);
  commands.addCommand(crashTest);
  commands.addCommand(dih);
  commands.addCommand(peak);
  commands.addCommand(bootyshake);
  commands.addCommand(update);
  commands.addCommand(status);
  commands.addCommand(todo);
  commands.addCommand(ai);
  commands.addCommand(lookup);
  commands.addCommand(lockdown);
  commands.addCommand(dipping);
  commands.addCommand(carter);

  commands.onCommandError.listen((error) async {
    if (error is CommandNotFoundException) return;

    if (error is CheckFailedException &&
        (error.failed.name == 'Lockdown' ||
            error.failed.name == 'ResponseCooldown')) {
      return;
    }
  });

  final client = await Nyxx.connectGateway(
    getBotToken(),
    GatewayIntents.allUnprivileged | GatewayIntents.messageContent,
    options: GatewayClientOptions(plugins: [logging, cliIntegration, commands]),
  );
  setCrashReporterClient(client);

  final botUser = await client.user.get();

  client.onMessageCreate.listen((event) async {
    if (event.message.author.id == botUser.id &&
        event.message.author.id != Fred) {
      return;
    }
    if (event.message.author is User && (event.message.author as User).isBot) {
      return;
    }
    if (event.message.reference != null) return;

    final wasMentioned = event.message.mentions.any(
      (user) => user.id == botUser.id,
    );

    if (wasMentioned) {
      if (event.message.author.id != ownerId &&
          !ResponseCooldown.tryAccept(event.message.author.id.toString())) {
        return;
      }

      await event.message.channel.sendMessage(
        MessageBuilder(
          content: "Wsg Shawty 😏",
          referencedMessage: .reply(messageId: event.message.id),
        ),
      );
    }
  });
}

void _handleCrash(Object error, StackTrace stackTrace) {
  if (error is CommandNotFoundException) return;
  unawaited(reportCrashAndExit(error, stackTrace));
}
