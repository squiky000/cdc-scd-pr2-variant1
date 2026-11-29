SELECT customer_id, owner_name, status, valid_from, valid_to, is_current
FROM customer_history ORDER BY valid_from;
SELECT owner_name, status FROM customer_history
WHERE customer_id = 42 AND valid_from <= '2026-03-01 00:00:00+00'
  AND (valid_to > '2026-03-01 00:00:00+00' OR valid_to IS NULL);
SELECT count(*) AS versions, (SELECT count(*) FROM processed_events) AS unique_events
FROM customer_history;
