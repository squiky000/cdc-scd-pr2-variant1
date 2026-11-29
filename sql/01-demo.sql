-- Небольшой последовательный пример обработки событий после CDC.
CREATE TABLE customer_history (
  customer_id integer NOT NULL,
  owner_name text NOT NULL,
  status text NOT NULL,
  valid_from timestamptz NOT NULL,
  valid_to timestamptz,
  is_current boolean NOT NULL,
  PRIMARY KEY (customer_id, valid_from),
  CHECK (valid_to IS NULL OR valid_to > valid_from),
  CHECK (is_current = (valid_to IS NULL))
);
CREATE UNIQUE INDEX one_current_version ON customer_history(customer_id) WHERE is_current;
CREATE TABLE processed_events (event_id text PRIMARY KEY);

CREATE FUNCTION apply_event(eid text, cid integer, owner_value text, status_value text, event_time timestamptz)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE previous customer_history%ROWTYPE;
BEGIN
  -- Сериализация изменений одной сущности в рамках транзакции.
  PERFORM pg_advisory_xact_lock(cid::bigint);
  INSERT INTO processed_events VALUES (eid) ON CONFLICT DO NOTHING;
  IF NOT FOUND THEN RETURN; END IF;
  SELECT * INTO previous FROM customer_history
    WHERE customer_id = cid AND is_current FOR UPDATE;
  IF FOUND THEN
    IF event_time <= previous.valid_from THEN
      RAISE EXCEPTION 'Out-of-order event for customer %', cid;
    END IF;
    IF previous.owner_name = owner_value AND previous.status = status_value THEN
      RETURN;
    END IF;
    UPDATE customer_history SET valid_to = event_time, is_current = false
      WHERE customer_id = cid AND is_current;
  END IF;
  INSERT INTO customer_history VALUES (cid, owner_value, status_value, event_time, NULL, true);
END $$;

SELECT apply_event('e1', 42, 'Иванов', 'активен', '2026-01-10 10:00:00+00');
SELECT apply_event('e2', 42, 'Петров', 'активен', '2026-03-10 10:00:00+00');
SELECT apply_event('e2', 42, 'Петров', 'активен', '2026-03-10 10:00:00+00');
SELECT apply_event('e3', 42, 'Петров', 'закрыт', '2026-04-01 10:00:00+00');
