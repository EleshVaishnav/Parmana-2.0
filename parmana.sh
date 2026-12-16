#!/usr/bin/env bash
set -e

# Resolve symlink to the real Parmana-2.0 directory (macOS + Linux safe)
SOURCE="${BASH_SOURCE[0]}"
while [ -L "$SOURCE" ]; do
  DIR="$(cd -P "$(dirname "$SOURCE")" && pwd)"
  SOURCE="$(readlink "$SOURCE")"
  [[ "$SOURCE" != /* ]] && SOURCE="$DIR/$SOURCE"
done
ROOT_DIR="$(cd -P "$(dirname "$SOURCE")" && pwd)"

cd "$ROOT_DIR"

if [ ! -x "$ROOT_DIR/.venv/bin/python" ]; then
  bash "$ROOT_DIR/install.sh"
fi

exec "$ROOT_DIR/.venv/bin/python" -W ignore "$ROOT_DIR/main.py" "$@"
