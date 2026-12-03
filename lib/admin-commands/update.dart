import 'dart:io';

import 'package:ash__dart/token.dart';
import 'package:nyxx/nyxx.dart';
import 'package:nyxx_commands/nyxx_commands.dart';

const String _projectDir = '/home/brady-husong/Bots/Ash';
const String _dartExecutable = '/usr/bin/dart';

Future<ProcessResult> _run(String executable, List<String> arguments) {
  return Process.run(executable, arguments, workingDirectory: _projectDir);
}

bool _hasOnlyPubspecLockChanges(String status) {
  final changes = status
      .split('\n')
      .where((line) => line.trim().isNotEmpty)
      .toList();

  return changes.isNotEmpty &&
      changes.every((line) {
        if (line.length < 4 || line.substring(3).trim() != 'pubspec.lock') {
          return false;
        }

        return line.substring(0, 2) == ' M';
      });
}

String _output(ProcessResult result) {
  final stdoutText = result.stdout.toString().trim();
  final stderrText = result.stderr.toString().trim();

  return [stdoutText, stderrText].where((text) => text.isNotEmpty).join('\n');
}

final update = ChatCommand(
  'update',
  'Update Ash from GitHub and restart the bot (use force to continue with local changes)',
  (ChatContext context, [String mode = '']) async {
    if (context.user.id != Snowflake(getOwnerId())) {
      await context.respond(
        MessageBuilder(content: 'You\'re not my twin, gng ✌️🥀 '),
      );
      return;
    }

    final normalizedMode = mode.toLowerCase();
    if (normalizedMode.isNotEmpty && normalizedMode != 'force') {
      await context.respond(
        MessageBuilder(content: 'Use `update` or `update force`.'),
      );
      return;
    }

    final force = normalizedMode == 'force';
    await context.respond(
      MessageBuilder(content: 'Ash update started. Please wait...'),
    );

    try {
      var result = await _run('git', [
        'status',
        '--porcelain',
        '--untracked-files=all',
      ]);

      if (result.exitCode != 0) {
        await context.respond(
          MessageBuilder(content: 'Could not check Git status.'),
        );
        return;
      }

      final localChanges = result.stdout.toString();
      if (!force &&
          localChanges.trim().isNotEmpty &&
          !_hasOnlyPubspecLockChanges(localChanges)) {
        await context.respond(
          MessageBuilder(
            content:
                'Update cancelled: the server has uncommitted changes. '
                'Commit, stash, or resolve them first, or use `update force` '
                'to attempt a safe fast-forward.',
          ),
        );
        return;
      }

      result = await _run('git', ['fetch', 'origin']);
      if (result.exitCode != 0) {
        await context.respond(
          MessageBuilder(content: 'Git fetch failed:\n${_output(result)}'),
        );
        return;
      }

      result = await _run('git', ['pull', '--ff-only', 'origin', 'main']);
      if (result.exitCode != 0) {
        await context.respond(
          MessageBuilder(
            content:
                'Git pull failed; Ash was not restarted. Git does not clean '
                'or reset local/untracked files.\n${_output(result)}',
          ),
        );
        return;
      }

      final currentDart = await _run(_dartExecutable, ['--version']);
      if (currentDart.exitCode != 0) {
        await context.respond(
          MessageBuilder(
            content:
                'Could not check the installed Dart SDK:\n'
                '${_output(currentDart)}',
          ),
        );
        return;
      }

      result = await _run('sudo', ['-n', 'apt-get', 'update']);
      if (result.exitCode != 0) {
        await context.respond(
          MessageBuilder(
            content:
                'Could not refresh APT package metadata. Ash was not '
                'restarted.\n${_output(result)}',
          ),
        );
        return;
      }

      result = await _run('sudo', [
        '-n',
        'apt-get',
        'install',
        '--only-upgrade',
        '-y',
        'dart',
      ]);
      if (result.exitCode != 0) {
        await context.respond(
          MessageBuilder(
            content:
                'Dart SDK update failed. Ash was not restarted.\n'
                '${_output(result)}',
          ),
        );
        return;
      }

      final updatedDart = await _run(_dartExecutable, ['--version']);
      if (updatedDart.exitCode != 0) {
        await context.respond(
          MessageBuilder(
            content:
                'Could not verify the Dart SDK after updating:\n'
                '${_output(updatedDart)}',
          ),
        );
        return;
      }

      final currentVersion = _output(currentDart);
      final updatedVersion = _output(updatedDart);
      final dartStatus = currentVersion == updatedVersion
          ? 'Dart SDK is up to date ($updatedVersion).'
          : 'Dart SDK updated to $updatedVersion.';

      result = await _run(_dartExecutable, ['pub', 'get']);
      if (result.exitCode != 0) {
        await context.respond(
          MessageBuilder(
            content:
                'Dependency installation failed. '
                'Ash was not restarted.\n${_output(result)}',
          ),
        );
        return;
      }

      result = await _run(_dartExecutable, ['pub', 'upgrade']);
      if (result.exitCode != 0) {
        await context.respond(
          MessageBuilder(
            content:
                'Dependency upgrade failed. Ash was not restarted.\n'
                '${_output(result)}',
          ),
        );
        return;
      }

      await context.respond(
        MessageBuilder(
          content:
              'Ash updated. $dartStatus Dependencies installed and upgraded '
              '(pubspec.lock may have changed). Restarting Ash now!',
        ),
      );

      final restart = await Process.run('sudo', [
        '-n',
        '/usr/bin/systemctl',
        'restart',
        'ash.service',
      ], workingDirectory: _projectDir);

      if (restart.exitCode != 0) {
        stderr.writeln('Ash restart failed: ${_output(restart)}');
        await context.respond(
          MessageBuilder(
            content:
                'Ash updated, but the service could not restart. '
                'Check the server logs.',
          ),
        );
      }
    } catch (error, stackTrace) {
      stderr.writeln('Ash update failed: $error');
      stderr.writeln(stackTrace);
      await context.respond(
        MessageBuilder(
          content: 'Ash update failed. Check the server logs for details.',
        ),
      );
    }
  },
);
