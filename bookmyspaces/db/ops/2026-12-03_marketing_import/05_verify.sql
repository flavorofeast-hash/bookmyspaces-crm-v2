-- VERIFY — read-only. Counts after the import.
SELECT 'All opportunities' AS scope, COALESCE(classification, '(not classified)') AS classification,
       CASE status WHEN 'new' THEN 'NEW' WHEN 'reviewed' THEN 'REVIEWED' WHEN 'approved' THEN 'APPROVED FOR POSTING' WHEN 'posted' THEN 'POSTED'
                   WHEN 'rejected' THEN 'REJECTED (Not suitable)' WHEN 'paid' THEN 'PAID ONLY' END AS crm_status, count(*) AS records
FROM crm.promo_opportunities GROUP BY 2, 3
UNION ALL
SELECT 'This import (monurama-research-2026-12-03)', 'TOTAL', NULL, count(*) FROM crm.promo_opportunities WHERE import_batch = 'monurama-research-2026-12-03'
UNION ALL
SELECT 'This import (monurama-research-2026-12-03)', 'approved or posted (must be 0)', NULL, count(*) FROM crm.promo_opportunities WHERE import_batch = 'monurama-research-2026-12-03' AND status IN ('approved','posted')
ORDER BY 1, 2, 3;
