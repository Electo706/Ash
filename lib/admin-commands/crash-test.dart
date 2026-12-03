import 'package:ash__dart/crash_reporter.dart';
import 'package:ash__dart/token.dart';
import 'package:nyxx/nyxx.dart';
import 'package:nyxx_commands/nyxx_commands.dart';

final crashTest = ChatCommand(
  'crash-test',
  'Test crash notification and restart',
  (ChatContext context) async {
    if (context.user.id != Snowflake(getOwnerId())) {
      await context.respond(
        MessageBuilder(content: 'You are not authorized to do that.'),
      );
      return;
    }

    await context.respond(MessageBuilder(content: 'OH NO MY PCCC...'));
    await reportCrashAndExit(
      StateError('Simulated crash requested by the owner.'),
      StackTrace.current,
    );
  },
);
