-- ROLLBACK THE SCHEMA (only if needed, and only after 90_rollback_import.sql).
-- Removes the columns added by 014 and 013. Only do this while the deployed CRM code does NOT include the 013/014 code
-- (the code from marketing-research.patch reads segment / campaign / audience size / frequency).
-- Stops if any row still holds data in these columns, so no research data is dropped silently.
BEGIN;
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM crm.promo_opportunities WHERE import_batch IS NOT NULL OR classification IS NOT NULL OR evidence_url IS NOT NULL
             OR segments IS NOT NULL OR audience_count IS NOT NULL OR fit_score IS NOT NULL
             OR segment IS NOT NULL OR campaign_recommendation IS NOT NULL OR audience_size IS NOT NULL OR post_frequency IS NOT NULL)
  THEN RAISE EXCEPTION 'Some opportunities still hold research data in the new columns. Nothing dropped.'; END IF;
END $$;
DROP INDEX IF EXISTS crm.promo_opportunities_import_batch;
ALTER TABLE crm.promo_opportunities DROP COLUMN IF EXISTS import_batch, DROP COLUMN IF EXISTS fit_score, DROP COLUMN IF EXISTS audience_count,
  DROP COLUMN IF EXISTS segments, DROP COLUMN IF EXISTS evidence_url, DROP COLUMN IF EXISTS classification,
  DROP COLUMN IF EXISTS post_frequency, DROP COLUMN IF EXISTS audience_size, DROP COLUMN IF EXISTS campaign_recommendation, DROP COLUMN IF EXISTS segment;
DELETE FROM crm.schema_migrations WHERE version IN ('013_marketing_research.sql', '014_opportunity_research_fields.sql');
COMMIT;
