import 'package:ash__dart/token.dart';
import 'package:nyxx/nyxx.dart';
import 'package:nyxx_commands/nyxx_commands.dart';

final deleteMessage = ChatCommand('d', 'Delete Ash’s replied-to message', (
  ChatContext context,
) async {
  if (context.user.id != Snowflake(getOwnerId())) {
    await context.respond(
      MessageBuilder(content: 'You are not authorized to do that.'),
    );
    return;
  }

  if (context is! MessageChatContext) {
    await context.respond(
      MessageBuilder(content: 'Reply to an Ash message with `delete`.'),
    );
    return;
  }

  final message = context.message.referencedMessage;
  if (message == null) {
    await context.respond(
      MessageBuilder(content: 'Reply to an Ash message with `delete`.'),
    );
    return;
  }

  if (message.author.id != context.client.user.id) {
    await context.respond(
      MessageBuilder(content: 'I can only delete my own messages.'),
    );
    return;
  }

  await message.delete();
  final confirmation = await context.respond(
    MessageBuilder(content: 'Deleted my replied-to message.'),
  );
  await Future<void>.delayed(const Duration(seconds: 5));
  await confirmation.delete();
});
