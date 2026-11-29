CREATE SCHEMA source;
CREATE SCHEMA mart;
CREATE TABLE source.accounts (id integer PRIMARY KEY, owner_name text NOT NULL, status text NOT NULL);
INSERT INTO source.accounts VALUES (42, 'Иванов', 'активен');
CREATE TABLE mart.account_history (
  version_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  account_id integer NOT NULL,
  owner_name text NOT NULL,
  status text NOT NULL,
  valid_from timestamptz NOT NULL,
  valid_to timestamptz,
  CHECK (valid_to IS NULL OR valid_to >= valid_from)
);
CREATE UNIQUE INDEX one_current ON mart.account_history(account_id) WHERE valid_to IS NULL;
CREATE TABLE mart.processed_events (
  topic text NOT NULL, partition_id integer NOT NULL, offset_id bigint NOT NULL,
  PRIMARY KEY (topic, partition_id, offset_id)
);
