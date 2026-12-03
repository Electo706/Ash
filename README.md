A sample command-line application with an entrypoint in `bin/`, library code
in `lib/`, and example unit test in `test/`.
# Ash-Dart

## Limit automatic systemd restarts

The `ash.service` restart guard tracks automatic restarts across systemd and
machine restarts. It allows up to 20 automatic restarts; once the count is
greater than 20, systemd skips starting Ash again.

Install the drop-in after deploying the repository at
`/home/brady-husong/Bots/Ash`:

```sh
sudo install -D -m 0644 \
  systemd/ash.service.d/restart-limit.conf \
  /etc/systemd/system/ash.service.d/restart-limit.conf
sudo systemctl daemon-reload
sudo systemctl restart ash.service
```

The count is stored in `/var/lib/ash/restart-count` and is not reset by
reboots or `systemctl reset-failed`. To start the count over, stop the service,
remove that file, and start the service again:

```sh
sudo systemctl stop ash.service
sudo rm /var/lib/ash/restart-count
sudo systemctl start ash.service
```

Uncaught Dart errors are sent to the bot owner by DM with a persistent crash
count and stack trace. The count is stored in `/var/lib/ash/crash-count`.

## Admin commands

The bot owner can run `restart` to restart `ash.service` without updating Ash.
The owner-only `crash-test` command sends a simulated crash DM and exits so
systemd restarts Ash.
Use `todo add "task description"`, `todo list`, `todo complete <number|all>`,
and `todo remove <number>` to manage a personal persistent to-do list. On
systemd, lists are stored in `/var/lib/ash/todos.json`.
Use `ai-lockdown on`, `ai-lockdown off`, or `ai-lockdown status` to disable or
re-enable the `ai` and `lookup` commands; the owner can still use them while
AI lockdown is enabled.
The bot owner can run `update` to fast-forward Ash from `origin/main`, update the
system Dart package through APT, run `dart pub get` and `dart pub upgrade`, and
restart the service. `pub upgrade` can change `pubspec.lock`.

Use `update force` to skip the clean-working-tree check. It still uses a
fast-forward-only Git pull; it does not run `git clean` or reset the repository.
Untracked files are preserved, and Git will stop the pull if local changes
conflict with incoming files. The regular update also allows a `pubspec.lock`
working-tree change left by its own `pub upgrade`.

The service account must be able to run the required APT commands and restart
`ash.service` with non-interactive `sudo` (`sudo -n`).

## Message cooldown

Each user can trigger a command or mention response once every five seconds.
Messages during that cooldown are ignored, not queued.
