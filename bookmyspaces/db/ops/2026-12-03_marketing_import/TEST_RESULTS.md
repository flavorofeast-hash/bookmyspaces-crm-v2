# Test results — migrations 013/014 and the opportunity import (kit v2)

Run locally on 3 Dec 2026 against PostgreSQL 16, on a simulated copy of the live database (migration 012, 6 hand-added places, Supabase-style `anon`/`authenticated` roles). **No live database was used.**

**49 passed · 0 failed**

| Result | Check |
|---|---|
| PASS | Simulated live DB is at migration 012 with 6 hand-added places |
| PASS | 00 preflight runs read-only |
| PASS | 03 dry run works BEFORE migrations, inside a read-only session |
| PASS | pre-migration dry run predicts 26 insert / 5 duplicate |
| PASS | 03 dry run file contains no DROP/CREATE/ALTER/TRUNCATE statements |
| PASS | 04 import file contains no DROP/DELETE/TRUNCATE/ALTER |
| PASS | 01 backup created |
| PASS | backup tables have RLS on and no anon/authenticated grants |
| PASS | 01 backup refuses to overwrite an existing backup |
| PASS | 02 migrations applied |
| PASS | 02 migrations re-run is a no-op |
| PASS | 013 + 014 recorded in schema_migrations (app will not re-apply) |
| PASS | anon/authenticated still have no access to opportunities |
| PASS | dry run has all requested columns |
| PASS | 03 dry run changes nothing |
| PASS | dry run predicts 26 insert / 5 duplicate |
| PASS | 04 import committed |
| PASS | 26 rows inserted with the batch tag |
| PASS | pre-existing 6 rows byte-for-byte unchanged |
| PASS | no imported row approved or posted |
| PASS | NOT SUITABLE ⇔ rejected, others NEW |
| PASS | 04 import re-run inserts nothing (idempotent) |
| PASS | …batch still 26 after re-run |
| PASS | duplicate by m.facebook.com URL with ?ref (Garia group) skipped |
| PASS | duplicate by upper-case URL with /about/ (Pärty Times) skipped |
| PASS | same-website duplicates (Google, Justdial, Bing) skipped |
| PASS | empty table: all 31 imported |
| PASS | every field of all 31 rows matches the research data (620 values compared) |
| PASS | duplicate by Facebook group ID (different URL path) skipped |
| PASS | 04b optional fill runs |
| PASS | 04b: existing names/URLs/statuses/rules/notes unchanged |
| PASS | 04b: 5 duplicates now carry the research classification |
| PASS | 92 undo of 04b restores the 5 existing rows exactly |
| PASS | 04b: imported rows untouched |
| PASS | 90 rollback refuses when an imported row is linked to a posting |
| PASS | …and deletes nothing |
| PASS | 90 rollback refuses when staff have edited an imported row |
| PASS | 90 rollback runs on an untouched import |
| PASS | rollback: 0 imported rows remain, 6 originals intact |
| PASS | rollback: originals identical to backup |
| PASS | 91 schema rollback runs once no research data remains |
| PASS | schema back to 012 shape (15 columns, versions removed) |
| PASS | 91 schema rollback refuses while research data exists |
| PASS | RLS setting, RLS policies and table grants identical before and after migrations + import |
| PASS | last-resort restore from backup works with the new columns in place |
| PASS | current live-style code (origin/simplify, without the patch) with 013 + 014 added: 140/140 tests |
| PASS | new code (marketing-research.patch) with 013 + 014: 141/141 tests, TypeScript clean |
| PASS | Marketing opportunities page renders all 31 imported rows; "Not suitable" filter shows the 10 rejected |
| PASS | editing an imported row in the CRM keeps all 014 research fields |
