-- BACKUP — copies the opportunities table and the migration log into a separate schema. Does not change crm tables.
-- Fails (and changes nothing) if the backup schema already exists, so an earlier backup is never overwritten.
BEGIN;
CREATE SCHEMA crm_backup_20261203;
CREATE TABLE crm_backup_20261203.promo_opportunities AS SELECT * FROM crm.promo_opportunities;
CREATE TABLE crm_backup_20261203.schema_migrations AS SELECT * FROM crm.schema_migrations;
ALTER TABLE crm_backup_20261203.promo_opportunities ENABLE ROW LEVEL SECURITY;
ALTER TABLE crm_backup_20261203.schema_migrations ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON SCHEMA crm_backup_20261203 FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA crm_backup_20261203 FROM PUBLIC;
DO $$ DECLARE r text; BEGIN
  FOREACH r IN ARRAY ARRAY['anon','authenticated'] LOOP
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN
      EXECUTE format('REVOKE ALL ON SCHEMA crm_backup_20261203 FROM %I', r);
      EXECUTE format('REVOKE ALL ON ALL TABLES IN SCHEMA crm_backup_20261203 FROM %I', r);
    END IF;
  END LOOP;
END $$;
COMMIT;
SELECT (SELECT count(*) FROM crm.promo_opportunities) AS live_rows, (SELECT count(*) FROM crm_backup_20261203.promo_opportunities) AS backup_rows;
