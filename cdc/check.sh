#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
docker compose up -d --build
for i in $(seq 1 90); do
  if curl -fsS http://127.0.0.1:8083/connectors >/dev/null; then break; fi
  sleep 2
done
curl -fsS -X PUT -H 'Content-Type: application/json' \
  --data @cdc/config.json http://127.0.0.1:8083/connectors/accounts-connector/config

query() {
  docker compose exec -T db psql -X -At -v ON_ERROR_STOP=1 -U student -d history_demo -c "$1"
}
await_value() {
  local sql="$1" expected="$2" value=""
  for i in $(seq 1 90); do
    value="$(query "$sql")"
    if [ "$value" = "$expected" ]; then return; fi
    sleep 2
  done
  echo "Expected $expected, got $value" >&2
  docker compose logs --tail=100 connect consumer >&2
  exit 1
}
await_value "SELECT count(*) FROM mart.account_history WHERE account_id=42 AND owner_name='Иванов' AND valid_to IS NULL" "1"
query "UPDATE source.accounts SET owner_name='Петров' WHERE id=42"
await_value "SELECT count(*) FROM mart.account_history WHERE account_id=42 AND owner_name='Петров' AND valid_to IS NULL" "1"
query "UPDATE source.accounts SET status='закрыт' WHERE id=42"
await_value "SELECT count(*) FROM mart.account_history WHERE account_id=42 AND status='закрыт' AND valid_to IS NULL" "1"
await_value "SELECT count(*) FROM mart.account_history WHERE account_id=42" "3"
query "SELECT account_id,owner_name,status,valid_from,valid_to FROM mart.account_history ORDER BY version_id"
query "SELECT owner_name FROM mart.account_history WHERE account_id=42 AND valid_from <= (SELECT min(valid_to) FROM mart.account_history) - interval '1 millisecond' AND (valid_to IS NULL OR valid_to > (SELECT min(valid_to) FROM mart.account_history) - interval '1 millisecond')"
docker compose ps
