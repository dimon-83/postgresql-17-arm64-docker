#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=${1:-/data/postgresql}
UID_VAL=${UID_OVERRIDE:-999}
GID_VAL=${GID_OVERRIDE:-999}

mkdir -p "$ROOT_DIR/data" "$ROOT_DIR/logs" "$ROOT_DIR/ssl" "$ROOT_DIR/init" "$ROOT_DIR/backups"
chown -R "$UID_VAL":"$GID_VAL" "$ROOT_DIR/data" "$ROOT_DIR/logs" "$ROOT_DIR/ssl" "$ROOT_DIR/backups"
chmod 700 "$ROOT_DIR/data" "$ROOT_DIR/logs" "$ROOT_DIR/ssl"

if [ -f "$ROOT_DIR/ssl/server.key" ]; then
  chown "$UID_VAL":"$GID_VAL" "$ROOT_DIR/ssl/server.key"
  chmod 600 "$ROOT_DIR/ssl/server.key"
fi

if [ -f "$ROOT_DIR/ssl/server.crt" ]; then
  chown "$UID_VAL":"$GID_VAL" "$ROOT_DIR/ssl/server.crt"
fi
