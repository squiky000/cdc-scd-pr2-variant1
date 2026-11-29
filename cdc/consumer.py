"""Apply Debezium account events to a transactional Type 2 history."""
import json
import time
from datetime import datetime, timezone

import psycopg2
from kafka import KafkaConsumer
from kafka.errors import NoBrokersAvailable

while True:
    try:
        consumer = KafkaConsumer(
            "dbserver.source.accounts", bootstrap_servers="kafka:9092",
            group_id="account-history", auto_offset_reset="earliest",
            enable_auto_commit=False,
            value_deserializer=lambda value: json.loads(value) if value else None,
        )
        break
    except NoBrokersAvailable:
        time.sleep(3)

db = psycopg2.connect(host="db", dbname="history_demo", user="student",
                      password="local-demo-only")
for message in consumer:
    event = message.value
    if not event:
        consumer.commit()
        continue
    payload = event.get("payload", event)
    operation = payload["op"]
    before, after = payload.get("before"), payload.get("after")
    account = after if after else before
    if operation not in ("r", "c", "u", "d") or not account:
        raise ValueError("Unsupported CDC event")
    source_ms = payload["source"].get("ts_ms") or payload["ts_ms"]
    occurred = datetime.fromtimestamp(source_ms / 1000, tz=timezone.utc)
    with db:
        with db.cursor() as cur:
            cur.execute(
                "INSERT INTO mart.processed_events VALUES (%s,%s,%s) ON CONFLICT DO NOTHING RETURNING 1",
                (message.topic, message.partition, message.offset),
            )
            if cur.fetchone():
                cur.execute("SELECT pg_advisory_xact_lock(%s)", (account["id"],))
                cur.execute(
                    "SELECT version_id, owner_name, status, valid_from FROM mart.account_history "
                    "WHERE account_id=%s AND valid_to IS NULL FOR UPDATE", (account["id"],),
                )
                current = cur.fetchone()
                changed = operation == "d" or not current or (
                    current[1], current[2]
                ) != (account["owner_name"], account["status"])
                if current and changed:
                    if occurred < current[3]:
                        raise ValueError("Out-of-order event requires reconciliation")
                    cur.execute("UPDATE mart.account_history SET valid_to=%s WHERE version_id=%s",
                                (occurred, current[0]))
                if operation != "d" and changed:
                    cur.execute(
                        "INSERT INTO mart.account_history(account_id,owner_name,status,valid_from) "
                        "VALUES (%s,%s,%s,%s)",
                        (account["id"], account["owner_name"], account["status"], occurred),
                    )
    consumer.commit()
    print(f"Applied {operation} account={account['id']} offset={message.offset}", flush=True)
