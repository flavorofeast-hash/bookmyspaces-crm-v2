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
