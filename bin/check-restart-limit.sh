#!/usr/bin/env bash
set -eu

unit=ash.service
state_file=/var/lib/ash/restart-count

restart_count=$(systemctl show "$unit" --property=NRestarts --value) || {
  echo "Could not read the automatic restart count for $unit." >&2
  exit 1
}

if [[ ! "$restart_count" =~ ^[0-9]+$ ]]; then
  echo "Invalid automatic restart count for $unit: $restart_count" >&2
  exit 1
fi

previous_count=0
total_count=0
if [[ -f "$state_file" ]]; then
  if ! read -r previous_count total_count < "$state_file"; then
    echo "Could not read the persisted restart count from $state_file." >&2
    exit 1
  fi
  if [[ ! "$previous_count" =~ ^[0-9]+$ || ! "$total_count" =~ ^[0-9]+$ ]]; then
    echo "Invalid persisted restart count in $state_file." >&2
    exit 1
  fi
fi

if (( restart_count > previous_count )); then
  total_count=$((total_count + restart_count - previous_count))
elif (( restart_count < previous_count )); then
  total_count=$((total_count + restart_count))
fi

temporary_file="${state_file}.$$"
if ! printf '%s %s\n' "$restart_count" "$total_count" > "$temporary_file"; then
  echo "Could not write the persisted restart count to $state_file." >&2
  exit 1
fi
if ! mv "$temporary_file" "$state_file"; then
  echo "Could not update the persisted restart count at $state_file." >&2
  rm -f "$temporary_file"
  exit 1
fi

if (( total_count > 20 )); then
  echo "$unit has restarted automatically more than 20 times; stopping restart attempts." >&2
  exit 1
fi
