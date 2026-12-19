#!/bin/sh
# Periodic pg_dump into /backups (a named volume). Env: BACKUP_INTERVAL (s), BACKUP_KEEP_DAYS.
set -eu
PGPASSWORD="$(cat /run/secrets/db_password)"
export PGPASSWORD
while true; do
  f="/backups/notes-$(date +%F-%H%M).sql.gz"
  if pg_dump | gzip > "$f.tmp"; then
    mv "$f.tmp" "$f"
    echo "backup written: $f ($(wc -c < "$f") bytes)"
  else
    rm -f "$f.tmp"
    echo "backup FAILED" >&2
  fi
  find /backups -name 'notes-*.sql.gz' -mtime +"${BACKUP_KEEP_DAYS:-7}" -delete
  sleep "${BACKUP_INTERVAL:-86400}"
done
