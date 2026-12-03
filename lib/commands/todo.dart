import 'dart:io';

import 'package:ash__dart/todo_service.dart';
import 'package:nyxx/nyxx.dart';
import 'package:nyxx_commands/nyxx_commands.dart';

final todo = ChatCommand('todo', 'Manage your personal to-do list', (
  ChatContext context,
  String action, [
  String? value,
]) async {
  final userId = context.user.id.toString();
  final normalizedAction = action.toLowerCase();

  try {
    switch (normalizedAction) {
      case 'add':
        final text = value?.trim();
        if (text == null || text.isEmpty) {
          await context.respond(
            MessageBuilder(
              content: 'Use `todo add "task description"` to add a to-do.',
            ),
          );
          return;
        }
        if (text.length > 1000) {
          await context.respond(
            MessageBuilder(
              content: 'To-do descriptions must be 1000 characters or fewer.',
            ),
          );
          return;
        }

        final item = await TodoService.add(userId, text);
        await context.respond(
          MessageBuilder(
            content: 'Added to-do #${item.id}: ${item.text}',
            allowedMentions: AllowedMentions(parse: [], users: [], roles: []),
          ),
        );
        return;

      case 'list':
        final items = await TodoService.list(userId);
        if (items.isEmpty) {
          await context.respond(
            MessageBuilder(
              content: 'Your to-do list is empty. Add one with `todo add "task description"`.',
            ),
          );
          return;
        }

        await _respondWithList(context, items);
        return;

      case 'complete':
      case 'done':
        if (value?.toLowerCase() == 'all') {
          final count = await TodoService.completeAll(userId);
          await context.respond(
            MessageBuilder(
              content: count == 0
                  ? 'There are no unfinished to-dos.'
                  : 'Marked $count to-do${count == 1 ? '' : 's'} done.',
            ),
          );
          return;
        }

        final id = int.tryParse(value ?? '');
        if (id == null || id < 1) {
          await context.respond(
            MessageBuilder(
              content: 'Use `todo complete <number>` or `todo complete all`.',
            ),
          );
          return;
        }

        final item = await TodoService.complete(userId, id);
        await context.respond(
          MessageBuilder(
            content: item == null
                ? 'To-do #$id was not found.'
                : 'Marked to-do #$id done.',
          ),
        );
        return;

      case 'remove':
        final id = int.tryParse(value ?? '');
        if (id == null || id < 1) {
          await context.respond(
            MessageBuilder(content: 'Use `todo remove <number>`.'),
          );
          return;
        }

        final item = await TodoService.remove(userId, id);
        await context.respond(
          MessageBuilder(
            content: item == null
                ? 'To-do #$id was not found.'
                : 'Removed to-do #$id.',
          ),
        );
        return;

      default:
        await context.respond(
          MessageBuilder(
            content: 'Use `todo add "task"`, `todo list`, `todo complete <number|all>`, or `todo remove <number>`.',
          ),
        );
    }
  } on FileSystemException catch (error) {
    await context.respond(
      MessageBuilder(
        content: 'Could not access to-do storage: ${error.message}',
      ),
    );
  } on FormatException {
    await context.respond(
      MessageBuilder(
        content: 'To-do storage is malformed. Check the saved todos.json file.',
      ),
    );
  }
});

Future<void> _respondWithList(ChatContext context, List<TodoItem> items) async {
  var message = 'Your to-dos:';
  for (final item in items) {
    final marker = item.isDone ? 'x' : ' ';
    final line = '\n[$marker] #${item.id} - ${item.text}';
    if (message.length + line.length > 1900) {
      await context.respond(
        MessageBuilder(
          content: message,
          allowedMentions: AllowedMentions(parse: [], users: [], roles: []),
        ),
      );
      message = 'Your to-dos (continued):$line';
    } else {
      message += line;
    }
  }
  await context.respond(
    MessageBuilder(
      content: message,
      allowedMentions: AllowedMentions(parse: [], users: [], roles: []),
    ),
  );
}
