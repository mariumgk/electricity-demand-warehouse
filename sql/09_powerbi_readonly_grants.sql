-- Create bi_reader with a secure password separately; do not commit the password.
GRANT CONNECT ON DATABASE postgres TO bi_reader;
GRANT USAGE ON SCHEMA warehouse, analytics TO bi_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA warehouse TO bi_reader;
GRANT SELECT ON analytics.vw_daily_coverage TO bi_reader;
