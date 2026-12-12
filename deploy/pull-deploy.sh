#!/bin/bash
# Pull a static site's git clone up to date and print one line about what
# happened. Meant to run from cron under flock, with its output sent to the
# system log by logger; see AUTO_DEPLOY.md next to this file.
#
# Usage: pull-deploy.sh /path/to/clone
# Exit status: 0 when up to date or updated, 1 when the pull failed.

set -u

repo=${1:?usage: pull-deploy.sh /path/to/clone}
limit=120   # seconds before a stuck pull is killed

before=$(git -C "$repo" rev-parse --short HEAD) || exit 1

if out=$(timeout "$limit" git -C "$repo" pull --ff-only 2>&1); then
  after=$(git -C "$repo" rev-parse --short HEAD)
  if [ "$before" = "$after" ]; then
    echo "up to date at $after"
  else
    echo "updated $before -> $after"
    git -C "$repo" log --oneline "$before..$after"
  fi
else
  echo "pull FAILED: $out"
  exit 1
fi
