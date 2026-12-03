-- PREFLIGHT — read-only. Run first and keep the result. Changes nothing.
SELECT
  (SELECT max(version) FROM crm.schema_migrations) AS latest_migration,
  (SELECT COALESCE(string_agg(version, ', ' ORDER BY version), 'none') FROM crm.schema_migrations WHERE version > '012_social_leads.sql') AS migrations_after_012,
  (SELECT count(*) FROM crm.promo_opportunities) AS opportunities_now,
  (SELECT string_agg(status || ':' || n, ', ') FROM (SELECT status, count(*) n FROM crm.promo_opportunities GROUP BY status) s) AS by_status,
  (SELECT count(*) FROM crm.promotion_events WHERE opportunity_id IS NOT NULL) AS postings_linked_to_opportunities,
  (SELECT string_agg(column_name, ', ' ORDER BY ordinal_position) FROM information_schema.columns
     WHERE table_schema = 'crm' AND table_name = 'promo_opportunities') AS opportunity_columns,
  (SELECT relrowsecurity FROM pg_class WHERE oid = 'crm.promo_opportunities'::regclass) AS rls_enabled,
  (SELECT count(*) FROM information_schema.role_table_grants WHERE table_schema = 'crm' AND table_name = 'promo_opportunities' AND grantee IN ('anon','authenticated')) AS public_role_grants,
  (SELECT count(*) FROM pg_policies WHERE schemaname = 'crm' AND tablename = 'promo_opportunities') AS rls_policies,
  (SELECT count(*) FROM information_schema.schemata WHERE schema_name = 'crm_backup_20261203') AS backup_schema_exists;
