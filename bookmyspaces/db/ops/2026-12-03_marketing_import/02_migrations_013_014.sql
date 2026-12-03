-- Applies migrations 013 and 014 exactly as in db/migrations/, in one transaction, and records them in crm.schema_migrations
-- so the CRM app does not apply them again when the new code is deployed. Adds nullable columns + one index only. Safe to run more than once.
BEGIN;
-- ===== 013_marketing_research.sql =====
-- Marketing research: who each place reaches and what to post there. Filled in by hand after reading each place's rules.
ALTER TABLE crm.promo_opportunities ADD COLUMN IF NOT EXISTS segment text;                  -- key from SEGMENTS in src/lib/promo.ts
ALTER TABLE crm.promo_opportunities ADD COLUMN IF NOT EXISTS campaign_recommendation text;
ALTER TABLE crm.promo_opportunities ADD COLUMN IF NOT EXISTS audience_size text;            -- only as publicly shown, e.g. "12K members (seen 03 Dec 2026)"
ALTER TABLE crm.promo_opportunities ADD COLUMN IF NOT EXISTS post_frequency text;

-- ===== 014_opportunity_research_fields.sql =====
-- Research details for marketing opportunities, kept separate from the CRM workflow status.
-- Adds nullable columns only: existing rows and existing code are unaffected. Safe to run more than once.
ALTER TABLE crm.promo_opportunities ADD COLUMN IF NOT EXISTS classification text
  CHECK (classification IN ('FREE PROMOTION ALLOWED','ADMIN APPROVAL REQUIRED','RULES UNKNOWN','PAID PROMOTION ONLY','NOT SUITABLE'));
ALTER TABLE crm.promo_opportunities ADD COLUMN IF NOT EXISTS evidence_url text;      -- page the rules/permission were read from
ALTER TABLE crm.promo_opportunities ADD COLUMN IF NOT EXISTS segments text[];        -- all target segment keys (segment = primary one)
ALTER TABLE crm.promo_opportunities ADD COLUMN IF NOT EXISTS audience_count integer CHECK (audience_count IS NULL OR audience_count >= 0); -- publicly shown members/followers
ALTER TABLE crm.promo_opportunities ADD COLUMN IF NOT EXISTS fit_score smallint CHECK (fit_score IS NULL OR fit_score BETWEEN 1 AND 3);
ALTER TABLE crm.promo_opportunities ADD COLUMN IF NOT EXISTS import_batch text;      -- set by bulk imports, so an import can be undone
CREATE INDEX IF NOT EXISTS promo_opportunities_import_batch ON crm.promo_opportunities (import_batch) WHERE import_batch IS NOT NULL;

INSERT INTO crm.schema_migrations (version) VALUES ('013_marketing_research.sql'), ('014_opportunity_research_fields.sql') ON CONFLICT (version) DO NOTHING;
COMMIT;

SELECT column_name, data_type FROM information_schema.columns
WHERE table_schema = 'crm' AND table_name = 'promo_opportunities' ORDER BY ordinal_position;
