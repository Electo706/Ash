import 'package:nyxx/nyxx.dart';
import 'package:nyxx_commands/nyxx_commands.dart';

import 'package:ash__dart/token.dart';
import 'package:ash__dart/lockdown_service.dart';

final aiLockdown = ChatCommand('ai-lockdown', 'Manage AI command lockdown', (
  ChatContext context,
  String action,
) async {
  if (context.user.id != Snowflake(getOwnerId())) {
    await context.respond(
      MessageBuilder(content: 'You are not authorized to do that.'),
    );
    return;
  }

  switch (action.toLowerCase()) {
    case 'on':
      await LockdownService.setAi(true);
      await context.respond(
        MessageBuilder(
          content: 'AI lockdown enabled. AI commands are now restricted.',
        ),
      );
      break;

    case 'off':
      await LockdownService.setAi(false);
      await context.respond(MessageBuilder(content: 'AI lockdown disabled.'));
      break;

    case 'status':
      await context.respond(
        MessageBuilder(
          content: LockdownService.aiEnabled
              ? 'AI lockdown is currently enabled.'
              : 'AI lockdown is currently disabled.',
        ),
      );
      break;

    default:
      await context.respond(
        MessageBuilder(content: 'Use `on`, `off`, or `status`.'),
      );
  }
});
