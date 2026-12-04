#!/usr/bin/env bash
# Same as `ai-kit setup`, run from the cloned folder.
exec "$(cd "$(dirname "$0")" && pwd)/ai-kit" setup "$@"
