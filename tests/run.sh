#!/usr/bin/env bash
# Run every tests/test_*.sh, each in its own throwaway HOME.
dir=$(cd "$(dirname "$0")" && pwd)
rc=0
for f in "$dir"/test_*.sh; do
  echo "== $(basename "$f")"
  h=$(mktemp -d)
  HOME=$h bash "$f" || rc=1
  rm -rf "$h"
done
exit $rc
