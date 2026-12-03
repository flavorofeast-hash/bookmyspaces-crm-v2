# Supabase execution guide — MonuRama marketing opportunities import (kit v2)

Batch name: `monurama-research-2026-12-03` · 31 researched opportunities · prepared 3 Dec 2026

**Nothing in this folder has been run on the live database.** You, the owner, run every step by hand in this order. There are three **STOP** points where you send me the result and wait for approval.

## Before you start

- Log in to **supabase.com** → open the BookMySpaces project (`psewvydpcmyerxfrweky`).
- In the left sidebar, click **SQL Editor** (the `>_` icon).
- At the top right of the editor, the role should show **postgres** (the default). Leave it as is.
- Choose a quiet time when staff are not adding marketing places in the CRM.
- **For every step:** click **+ New query** (or "New SQL snippet") so you start with an empty editor. Open the named file from this folder in Notepad, press **Ctrl+A**, then **Ctrl+C**, click into the empty editor and press **Ctrl+V**. Click the green **Run** button at the bottom right, or press **Ctrl+Enter**. The result appears in the panel below the editor.
- Run **one file per query**. Never paste two files together.
- **If you see a red error, or a pop-up warning about a "destructive" or "potentially dangerous" query, stop.** Click Cancel and send me a screenshot. Each file runs as a single transaction, so an error means nothing was changed.

| Kind | Files | Changes the database? |
|---|---|---|
| 🟢 Read-only checks | `00_preflight_readonly.sql`, `03_import_dry_run.sql`, `05_verify.sql` | No |
| 🟡 Backup | `01_backup.sql` | Adds a separate backup copy only |
| 🟠 Schema migrations | `02_migrations_013_014.sql` | Adds 10 empty columns + 1 index to the opportunities table |
| 🔴 Import | `04_import.sql` | Adds new opportunity rows only |
| ⚪ Optional, separate approval | `04b_optional_fill_research_into_duplicates.sql` | Fills empty research fields of existing duplicates |
| ⚫ Undo (only if needed) | `90_…`, `91_…`, `92_…` | See "Rollback" |

---

## Phase A — read-only (no changes at all)

### Step 1 · 🟢 Preflight → `00_preflight_readonly.sql`
Paste and click **Run**. You get **one row**. Check:

| Column | Must show |
|---|---|
| `latest_migration` | `012_social_leads.sql` |
| `migrations_after_012` | `none` |
| `rls_enabled` | `true` |
| `public_role_grants` | `0` |
| `backup_schema_exists` | `0` |
| `opportunities_now`, `by_status` | Note these numbers; you will compare them later |

If any of the "must show" values differ, **STOP** and send me a screenshot.

### Step 2 · 🟢 Dry run → `03_import_dry_run.sql`
This file is one single `SELECT`. It reads only, and works **before** any schema change. Paste and click **Run**. You get **32 rows**:
- **Row 1, `SUMMARY`:** e.g. `31 researched · 28 to insert · 3 skipped as duplicates · 0 already imported · insert: 18 NEW / 10 REJECTED`. Your numbers will differ.
- **Rows OPP-01 … OPP-31:** each shows `decision` = `INSERT` or `SKIP`. For SKIP, `skip_reason` and `duplicate_match` show which existing CRM record it matched.

**Export it:** above the results grid, click **Export** (or the download icon) → **Download CSV**. Save it as `dry_run_live_<date>.csv`.

### 🛑 STOP 1 — send me the preflight screenshot and the dry-run CSV
Attach both to this chat. The CSV contains only business names and links (no customer data). Wait for my review and your own approval before Phase B.

---

## Phase B — backup and schema (after approval)

### Step 3 · 🟡 Backup → `01_backup.sql`
Paste and click **Run**. Success is one row where `live_rows` = `backup_rows` (the same number as `opportunities_now` in step 1).
- This creates schema `crm_backup_20261203`, containing a copy of the opportunities table and the migration log. It is locked like the CRM tables: row-level security is on, and public roles have no access.
- If you see `schema "crm_backup_20261203" already exists`, nothing was overwritten. **STOP** and tell me.

### Step 4 · 🟠 Migrations 013 + 014 → `02_migrations_013_014.sql`
Paste and click **Run**. Success is a list of the table's columns (25 rows). The last ten are:
`segment, campaign_recommendation, audience_size, post_frequency, classification, evidence_url, segments, audience_count, fit_score, import_batch`.
- These columns are empty and optional. The CRM that is online now keeps working unchanged (tested: 140/140).
- Running this file again is harmless: it shows "already exists, skipping".

### Step 5 · 🟢 Preflight again → `00_preflight_readonly.sql`
- `latest_migration` = `014_opportunity_research_fields.sql`
- `migrations_after_012` = `013_marketing_research.sql, 014_opportunity_research_fields.sql`
- `rls_enabled` still `true`; `public_role_grants` still `0`; `backup_schema_exists` = `1`

### Step 6 · 🟢 Dry run again → `03_import_dry_run.sql`
The SUMMARY must equal step 2's. Download the CSV again.

### 🛑 STOP 2 — send me the step 3–6 screenshots and the second CSV
Wait for approval before the import.

---

## Phase C — import (after approval)

### Step 7 · 🔴 Import → `04_import.sql`
Paste and click **Run**. The result has the same columns as the dry run:
- SUMMARY: `… 0 to insert · <Y> skipped as duplicates · <X> already imported …`. Here **X** = the "to insert" number and **Y** = the "skipped" number from step 6.
- Every row that showed INSERT now shows `ALREADY IMPORTED`.
- If any safety check fails, you see a red error and **nothing is saved**.
- Running it again inserts nothing.

### Step 8 · 🟢 Verify → `05_verify.sql`
- `This import … TOTAL` = X.
- `approved or posted (must be 0)` = **0**.
- The "All opportunities" rows give the final counts by classification and status. Rows that existed before show `(not classified)`, and their totals equal step 1's.

### 🛑 STOP 3 — send me the step 7 and 8 screenshots
Then open the CRM → **Marketing → Free places to post / Marketing opportunities**. The imported places show as **New**, and the **Not suitable** filter shows the rejected ones.
With the current CRM code, classification and segments are saved but not yet shown on screen. They appear after the separately approved code deployment.

---

## Optional (only with separate approval)
`04b_optional_fill_research_into_duplicates.sql`: for rows skipped as duplicates, it copies research details into the existing record's **empty** research fields only. It never changes the name, link, status, rules or notes. To undo it, run `92_rollback_optional_fill.sql`.

## Rollback (only if needed — ask me first)
- **Undo the import:** run `90_rollback_import.sql`. It deletes only rows tagged `monurama-research-2026-12-03`. It refuses, and deletes nothing, if staff have edited an imported row or linked it to a posting. Rows that existed before are never touched.
- **Undo 04b:** run `92_rollback_optional_fill.sql`.
- **Remove the new columns** (rare): run `90` first, then `91_rollback_migrations_014_013.sql`. It refuses while any row still holds data in them. Never run it after the 013/014 code has been deployed.
- **Last resort, restore from the backup** (adds back missing rows only; works with or without the new columns):
  `insert into crm.promo_opportunities (id, platform, name, url, audience, category, free_posting, membership_required, rules, last_checked, status, notes, created_by, created_at, updated_at) select b.* from crm_backup_20261203.promo_opportunities b where not exists (select 1 from crm.promo_opportunities o where o.id = b.id);`
- When you are satisfied (e.g. after a month), the backup can be removed with `drop schema crm_backup_20261203 cascade;`.

## What no step does
No step joins Facebook groups, posts anything or contacts anyone. No opportunity is set to "Approved for posting". No code is pushed or deployed. The RLS setting, RLS policies and table permissions on `crm.promo_opportunities` stay exactly as they are (tested).
