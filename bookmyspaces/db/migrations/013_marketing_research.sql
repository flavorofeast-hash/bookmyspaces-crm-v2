-- Marketing research: who each place reaches and what to post there. Filled in by hand after reading each place's rules.
ALTER TABLE crm.promo_opportunities ADD COLUMN IF NOT EXISTS segment text;                  -- key from SEGMENTS in src/lib/promo.ts
ALTER TABLE crm.promo_opportunities ADD COLUMN IF NOT EXISTS campaign_recommendation text;
ALTER TABLE crm.promo_opportunities ADD COLUMN IF NOT EXISTS audience_size text;            -- only as publicly shown, e.g. "12K members (seen 03 Dec 2026)"
ALTER TABLE crm.promo_opportunities ADD COLUMN IF NOT EXISTS post_frequency text;
