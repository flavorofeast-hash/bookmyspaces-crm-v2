#!/usr/bin/env bash
# Local test harness used to produce TEST_RESULTS.md (cloud workspace paths; for reference only — never point it at the live database).
set -uo pipefail
OPS=/home/claude/crm/bookmyspaces/db/ops/2026-12-03_marketing_import
PQ="psql -h /tmp -p 5433 -U postgres -v ON_ERROR_STOP=1 -P pager=off -q"
R=/home/claude/mr/results.txt; : > $R
pass(){ echo "PASS  $1" | tee -a $R; }; fail(){ echo "FAIL  $1" | tee -a $R; }
check(){ if [ "$2" = "$3" ]; then pass "$1"; else fail "$1 (got '$2', expected '$3')"; fi; }
fresh(){ $PQ -c "DROP DATABASE IF EXISTS $1" -c "CREATE DATABASE $1 TEMPLATE crm_live_sim_base"; }
q(){ $PQ -d $1 -Atc "$2"; }
# base = simulated live at 012 with 6 existing rows (from dump)
$PQ -c "DROP DATABASE IF EXISTS crm_live_sim_base" -c "CREATE DATABASE crm_live_sim_base"
pg_restore -h /tmp -p 5433 -U postgres -d crm_live_sim_base /tmp/crm_live_sim_before.dump
check "Simulated live DB is at migration 012 with 6 hand-added places" "$(q crm_live_sim_base "select max(version)||'/'||(select count(*) from crm.promo_opportunities) from crm.schema_migrations")" "012_social_leads.sql/6"

# T1 full sequence on simulated live
fresh t1
$PQ -d t1 -f $OPS/00_preflight_readonly.sql >/dev/null && pass "00 preflight runs read-only"
PGOPTIONS='-c default_transaction_read_only=on' $PQ -d t1 -f $OPS/03_import_dry_run.sql > /home/claude/mr/dryrun_premigration.txt 2>&1 && pass "03 dry run works BEFORE migrations, inside a read-only session" || fail "dry run pre-migration"
grep -q "31 researched · 26 to insert · 5 skipped as duplicates · 0 already imported" /home/claude/mr/dryrun_premigration.txt && pass "pre-migration dry run predicts 26 insert / 5 duplicate" || fail "pre-migration summary"
check "03 dry run file contains no DROP/CREATE/ALTER/TRUNCATE statements" "$(grep -ciE '^\s*(drop|create|alter|truncate|insert into|update crm|delete from)' $OPS/03_import_dry_run.sql)" "0"
check "04 import file contains no DROP/DELETE/TRUNCATE/ALTER" "$(grep -ciE '^\s*(drop|delete|truncate|alter)' $OPS/04_import.sql)" "0"
$PQ -d t1 -f $OPS/01_backup.sql >/dev/null && pass "01 backup created"
check "backup tables have RLS on and no anon/authenticated grants" "$(q t1 "select (select count(*) from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='crm_backup_20261203' and c.relkind='r' and c.relrowsecurity)||'/'||(select count(*) from information_schema.role_table_grants where table_schema='crm_backup_20261203' and grantee in ('anon','authenticated'))")" "2/0"
$PQ -d t1 -f $OPS/01_backup.sql >/dev/null 2>&1 && fail "backup overwrote" || pass "01 backup refuses to overwrite an existing backup"
$PQ -d t1 -f $OPS/02_migrations_013_014.sql >/dev/null && pass "02 migrations applied"
$PQ -d t1 -f $OPS/02_migrations_013_014.sql >/dev/null 2>&1 && pass "02 migrations re-run is a no-op"
check "013 + 014 recorded in schema_migrations (app will not re-apply)" "$(q t1 "select count(*) from crm.schema_migrations where version in ('013_marketing_research.sql','014_opportunity_research_fields.sql')")" "2"
check "anon/authenticated still have no access to opportunities" "$(q t1 "select count(*) from information_schema.role_table_grants where table_schema='crm' and table_name='promo_opportunities' and grantee in ('anon','authenticated')")" "0"
H0=$(q t1 "select md5(string_agg(t::text,'|' order by id)) from crm.promo_opportunities t")
PGOPTIONS='-c default_transaction_read_only=on' $PQ -d t1 -f $OPS/03_import_dry_run.sql > /home/claude/mr/dryrun_simulated.txt 2>&1
head -3 /home/claude/mr/dryrun_simulated.txt | grep -q 'research_id.*opportunity_name.*platform.*url.*classification.*proposed_crm_status.*target_segments.*decision.*skip_reason.*duplicate_match' && pass "dry run has all requested columns" || fail "dry run columns"
check "03 dry run changes nothing" "$(q t1 "select md5(string_agg(t::text,'|' order by id)) from crm.promo_opportunities t")" "$H0"
grep -q "31 researched · 26 to insert · 5 skipped as duplicates · 0 already imported" /home/claude/mr/dryrun_simulated.txt && pass "dry run predicts 26 insert / 5 duplicate" || fail "dry run summary"
q t1 "select id, md5(t::text) from crm.promo_opportunities t order by id" > /tmp/t1_before
$PQ -d t1 -f $OPS/04_import.sql > /home/claude/mr/import_simulated.txt 2>&1 && pass "04 import committed"
check "26 rows inserted with the batch tag" "$(q t1 "select count(*) from crm.promo_opportunities where import_batch='monurama-research-2026-12-03'")" "26"
check "pre-existing 6 rows byte-for-byte unchanged" "$(q t1 "select id, md5(t::text) from crm.promo_opportunities t where import_batch is null order by id" | md5sum)" "$(md5sum < /tmp/t1_before)"
check "no imported row approved or posted" "$(q t1 "select count(*) from crm.promo_opportunities where import_batch is not null and status in ('approved','posted')")" "0"
check "NOT SUITABLE ⇔ rejected, others NEW" "$(q t1 "select count(*) from crm.promo_opportunities where import_batch is not null and ((classification='NOT SUITABLE') <> (status='rejected') or (classification<>'NOT SUITABLE' and status<>'new'))")" "0"
$PQ -d t1 -f $OPS/04_import.sql 2>&1 | grep "0 to insert · 5 skipped as duplicates · 26 already imported" >/dev/null && pass "04 import re-run inserts nothing (idempotent)" || fail "re-run"
check "…batch still 26 after re-run" "$(q t1 "select count(*) from crm.promo_opportunities where import_batch='monurama-research-2026-12-03'")" "26"
check "duplicate by m.facebook.com URL with ?ref (Garia group) skipped" "$(grep -c 'OPP-09.*| SKIP' /home/claude/mr/dryrun_simulated.txt)" "1"
check "duplicate by upper-case URL with /about/ (Pärty Times) skipped" "$(grep -c 'OPP-01.*| SKIP' /home/claude/mr/dryrun_simulated.txt)" "1"
check "same-website duplicates (Google, Justdial, Bing) skipped" "$(grep -cE 'OPP-0(2|3|5).*Same listing website' /home/claude/mr/dryrun_simulated.txt)" "3"

# T2 fidelity: empty opportunities table, all 31 imported, every field compared with the workbook data
fresh t2; $PQ -d t2 -c "DELETE FROM crm.promotion_events; DELETE FROM crm.promo_opportunities;"
$PQ -d t2 -f $OPS/02_migrations_013_014.sql >/dev/null; $PQ -d t2 -f $OPS/04_import.sql >/dev/null
check "empty table: all 31 imported" "$(q t2 "select count(*) from crm.promo_opportunities")" "31"
q t2 "select coalesce(json_agg(row_to_json(o)),'[]') from (select platform,name,url,audience,category,free_posting,membership_required,rules,last_checked::text,status,notes,segment,campaign_recommendation,audience_size,post_frequency,classification,evidence_url,segments,audience_count,fit_score from crm.promo_opportunities) o" > /tmp/t2.json
python3 - <<'PY' >> $R
import json
db={r['url']:r for r in json.load(open('/tmp/t2.json'))}; src=json.load(open('/home/claude/mr/rows.json'))
F=['platform','name','url','audience','category','free_posting','membership_required','rules','last_checked','status','notes','segment','campaign_recommendation','audience_size','post_frequency','classification','evidence_url','segments','audience_count','fit_score']
bad=[(s['rid'],f) for s in src for f in F if (db[s['url']][f] if s['url'] in db else '<missing>')!=s[f]]
print(('PASS' if not bad else 'FAIL')+f"  every field of all 31 rows matches the research data ({31*len(F)} values compared){'' if not bad else ' '+str(bad[:5])}")
PY

# T3 Facebook group ID with a different URL path
fresh t3; $PQ -d t3 -f $OPS/02_migrations_013_014.sql >/dev/null
$PQ -d t3 -c "INSERT INTO crm.promo_opportunities (platform,name,url) VALUES ('Facebook group','Mukundapur (post link)','https://web.facebook.com/groups/1069488897360718/posts/123456/')"
$PQ -d t3 -f $OPS/03_import_dry_run.sql 2>&1 | grep "OPP-11.*SKIP.*Same Facebook group ID" && pass "duplicate by Facebook group ID (different URL path) skipped" || fail "fb id dedupe"

# T4 optional fill into duplicates (on a copy of T1)
$PQ -c "DROP DATABASE IF EXISTS t4" -c "CREATE DATABASE t4 TEMPLATE t1"
q t4 "select id,name,url,status,rules,free_posting,membership_required,notes,platform,audience from crm.promo_opportunities where import_batch is null order by id" > /tmp/t4_before
q t4 "select id, md5(t::text) from crm.promo_opportunities t where import_batch is not null order by id" > /tmp/t4_imp_before
$PQ -d t4 -f $OPS/04b_optional_fill_research_into_duplicates.sql >/dev/null && pass "04b optional fill runs"
check "04b: existing names/URLs/statuses/rules/notes unchanged" "$(q t4 "select id,name,url,status,rules,free_posting,membership_required,notes,platform,audience from crm.promo_opportunities where import_batch is null order by id" | md5sum)" "$(md5sum < /tmp/t4_before)"
check "04b: 5 duplicates now carry the research classification" "$(q t4 "select count(*) from crm.promo_opportunities where import_batch is null and classification is not null")" "5"
$PQ -d t4 -f $OPS/92_rollback_optional_fill.sql >/dev/null && check "92 undo of 04b restores the 5 existing rows exactly" "$(q t4 "select count(*) from crm.promo_opportunities where import_batch is null and (classification is not null or evidence_url is not null or segments is not null or fit_score is not null)")" "0"
check "04b: imported rows untouched" "$(q t4 "select id, md5(t::text) from crm.promo_opportunities t where import_batch is not null order by id" | md5sum)" "$(md5sum < /tmp/t4_imp_before)"

# T5 rollback of import
$PQ -c "DROP DATABASE IF EXISTS t5" -c "CREATE DATABASE t5 TEMPLATE t1"
$PQ -d t5 -c "INSERT INTO crm.promotion_events (promotion_id, kind, opportunity_id) SELECT (SELECT id FROM crm.promotions LIMIT 1), 'posted', id FROM crm.promo_opportunities WHERE import_batch IS NOT NULL LIMIT 1"
$PQ -d t5 -f $OPS/90_rollback_import.sql >/dev/null 2>&1 && fail "rollback should refuse when a posting is linked" || pass "90 rollback refuses when an imported row is linked to a posting"
check "…and deletes nothing" "$(q t5 "select count(*) from crm.promo_opportunities where import_batch is not null")" "26"
$PQ -c "DROP DATABASE IF EXISTS t5b" -c "CREATE DATABASE t5b TEMPLATE t1"
$PQ -d t5b -c "UPDATE crm.promo_opportunities SET status='reviewed', updated_at=now()+interval '2 minutes' WHERE id=(SELECT id FROM crm.promo_opportunities WHERE import_batch IS NOT NULL LIMIT 1)"
$PQ -d t5b -f $OPS/90_rollback_import.sql >/dev/null 2>&1 && fail "rollback should refuse when staff edited" || pass "90 rollback refuses when staff have edited an imported row"
$PQ -c "DROP DATABASE IF EXISTS t5c" -c "CREATE DATABASE t5c TEMPLATE t1"
$PQ -d t5c -f $OPS/90_rollback_import.sql >/dev/null && pass "90 rollback runs on an untouched import"
check "rollback: 0 imported rows remain, 6 originals intact" "$(q t5c "select count(*) filter (where import_batch is not null)||'/'||count(*) from crm.promo_opportunities")" "0/6"
check "rollback: originals identical to backup" "$(q t5c "select count(*) from (select id,platform,name,url,audience,category,free_posting,membership_required,rules,last_checked,status,notes,created_by,created_at,updated_at from crm.promo_opportunities except select * from crm_backup_20261203.promo_opportunities) x")" "0"
$PQ -d t5c -f $OPS/91_rollback_migrations_014_013.sql >/dev/null && pass "91 schema rollback runs once no research data remains"
check "schema back to 012 shape (15 columns, versions removed)" "$(q t5c "select (select count(*) from information_schema.columns where table_schema='crm' and table_name='promo_opportunities')||'/'||(select max(version) from crm.schema_migrations)")" "15/012_social_leads.sql"
$PQ -d t1 -f $OPS/91_rollback_migrations_014_013.sql >/dev/null 2>&1 && fail "91 should refuse with data" || pass "91 schema rollback refuses while research data exists"
