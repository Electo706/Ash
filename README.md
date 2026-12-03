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
