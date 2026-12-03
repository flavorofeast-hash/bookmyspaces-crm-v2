-- ROLLBACK THE IMPORT — deletes only rows created by this import batch.
-- Stops without deleting anything if any imported row has since been used in a posting record or edited by staff,
-- so real work is never lost. Rows that existed before the import are never touched.
BEGIN;
DO $$ DECLARE used int; edited int; BEGIN
  SELECT count(*) INTO used FROM crm.promotion_events e JOIN crm.promo_opportunities o ON o.id = e.opportunity_id WHERE o.import_batch = 'monurama-research-2026-12-03';
  IF used > 0 THEN RAISE EXCEPTION '% posting record(s) point to imported opportunities. Nothing deleted. Review these rows by hand.', used; END IF;
  SELECT count(*) INTO edited FROM crm.promo_opportunities WHERE import_batch = 'monurama-research-2026-12-03' AND updated_at > created_at + interval '1 minute';
  IF edited > 0 THEN RAISE EXCEPTION '% imported row(s) were edited after the import. Nothing deleted. Review these rows by hand.', edited; END IF;
END $$;
DELETE FROM crm.promo_opportunities WHERE import_batch = 'monurama-research-2026-12-03';
COMMIT;
SELECT count(*) AS remaining_rows_from_import FROM crm.promo_opportunities WHERE import_batch = 'monurama-research-2026-12-03';
