import 'dart:async';
import 'dart:convert';
import 'dart:io';

class TodoItem {
  const TodoItem({required this.id, required this.text, required this.isDone});

  final int id;
  final String text;
  final bool isDone;
}

class TodoService {
  static Future<void> _queue = Future<void>.value();

  static Future<List<TodoItem>> list(String userId) {
    return _serialize(() async {
      final todos = await _read();
      return List.unmodifiable(todos[userId] ?? const []);
    });
  }

  static Future<TodoItem> add(String userId, String text) {
    return _serialize(() async {
      final todos = await _read();
      final userTodos = todos.putIfAbsent(userId, () => []);
      final nextId =
          userTodos.fold<int>(
            0,
            (largest, item) => item.id > largest ? item.id : largest,
          ) +
          1;
      final item = TodoItem(id: nextId, text: text, isDone: false);
      userTodos.add(item);
      await _write(todos);
      return item;
    });
  }

  static Future<TodoItem?> complete(String userId, int id) {
    return _serialize(() async {
      final todos = await _read();
      final userTodos = todos[userId];
      if (userTodos == null) return null;

      final index = userTodos.indexWhere((item) => item.id == id);
      if (index == -1) return null;

      final item = userTodos[index];
      if (!item.isDone) {
        userTodos[index] = TodoItem(id: item.id, text: item.text, isDone: true);
        await _write(todos);
      }
      return userTodos[index];
    });
  }

  static Future<int> completeAll(String userId) {
    return _serialize(() async {
      final todos = await _read();
      final userTodos = todos[userId];
      if (userTodos == null) return 0;

      var completedCount = 0;
      for (var index = 0; index < userTodos.length; index++) {
        final item = userTodos[index];
        if (item.isDone) continue;

        userTodos[index] = TodoItem(id: item.id, text: item.text, isDone: true);
        completedCount++;
      }

      if (completedCount > 0) await _write(todos);
      return completedCount;
    });
  }

  static Future<TodoItem?> remove(String userId, int id) {
    return _serialize(() async {
      final todos = await _read();
      final userTodos = todos[userId];
      if (userTodos == null) return null;

      final index = userTodos.indexWhere((item) => item.id == id);
      if (index == -1) return null;

      final removedItem = userTodos.removeAt(index);
      await _write(todos);
      return removedItem;
    });
  }

  static Future<T> _serialize<T>(Future<T> Function() operation) {
    final previous = _queue;
    final release = Completer<void>();
    _queue = release.future;

    return () async {
      await previous;
      try {
        return await operation();
      } finally {
        release.complete();
      }
    }();
  }

  static File get _file {
    final stateDirectory = Platform.environment['STATE_DIRECTORY'];
    final directory = stateDirectory == null || stateDirectory.isEmpty
        ? '.ash-state'
        : stateDirectory;
    return File('$directory/todos.json');
  }

  static Future<Map<String, List<TodoItem>>> _read() async {
    final file = _file;
    if (!await file.exists()) return {};

    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('To-do data must be a JSON object.');
    }

    final todos = <String, List<TodoItem>>{};
    for (final entry in decoded.entries) {
      final records = entry.value;
      if (records is! List) {
        throw const FormatException('To-do lists must be JSON arrays.');
      }

      final items = <TodoItem>[];
      for (final record in records) {
        if (record is! Map<String, dynamic>) {
          throw const FormatException('To-do items must be JSON objects.');
        }

        final id = record['id'];
        final text = record['text'];
        final isDone = record['done'];
        if (id is! int || text is! String || isDone is! bool) {
          throw const FormatException('A to-do item has invalid fields.');
        }
        items.add(TodoItem(id: id, text: text, isDone: isDone));
      }
      todos[entry.key] = items;
    }
    return todos;
  }

  static Future<void> _write(Map<String, List<TodoItem>> todos) async {
    final file = _file;
    await file.parent.create(recursive: true);

    final encoded = {
      for (final entry in todos.entries)
        entry.key: [
          for (final item in entry.value)
            {'id': item.id, 'text': item.text, 'done': item.isDone},
        ],
    };
    final temporaryFile = File('${file.path}.$pid.tmp');
    await temporaryFile.writeAsString(jsonEncode(encoded), flush: true);
    await temporaryFile.rename(file.path);
  }
}
