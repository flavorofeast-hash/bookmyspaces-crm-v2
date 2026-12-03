# Dry-run report — MonuRama marketing opportunities import (kit v2)

Batch `monurama-research-2026-12-03` · 31 researched rows · 3 Dec 2026

> **Simulated result from a local copy. It has not been run on the live database.** The live numbers come from running `03_import_dry_run.sql` in Supabase. That file is a single read-only SELECT statement.

## Columns in the dry-run result (CSV)

| Column | Meaning |
|---|---|
| `research_id` | OPP-01 … OPP-31 (workbook row). The first row is `SUMMARY` |
| `opportunity_name` | Group / page / directory name. On the SUMMARY row: the totals |
| `platform` | Facebook group, Instagram, Directory, Google Business Profile |
| `url` | Link as researched |
| `classification` | FREE PROMOTION ALLOWED / ADMIN APPROVAL REQUIRED / RULES UNKNOWN / NOT SUITABLE |
| `proposed_crm_status` | NEW, or REJECTED for NOT SUITABLE |
| `target_segments` | Research wording + CRM segment keys in [ ] |
| `decision` | `INSERT`, `SKIP` (duplicate of an existing record) or `ALREADY IMPORTED` (this batch is already in the CRM) |
| `skip_reason` | Same URL / Same Facebook group ID / Same listing website |
| `duplicate_match` | The existing record it matched: name, link, status, id |

## Expected totals

| Classification | Rows | CRM status after import |
|---|---|---|
| FREE PROMOTION ALLOWED | 5 | NEW |
| ADMIN APPROVAL REQUIRED | 3 | NEW |
| RULES UNKNOWN | 13 | NEW |
| PAID PROMOTION ONLY | 0 | NEW |
| NOT SUITABLE | 10 | REJECTED |
| **Total** | **31** | 21 NEW · 10 REJECTED · 0 approved for posting |

Duplicates are skipped, so the number inserted on live = 31 − duplicates found. Likely duplicates on live are Google Business Profile, Bing Places and Justdial, because staff already added these by hand.

## Simulated dry run

The local copy is set up like live (migration 012, 6 hand-added places). Their links were deliberately written differently: Google, Bing, Justdial, the Garia group as `m.facebook.com/…?ref=share`, Pärty Times in capitals with `/about/`, and one unrelated site.

**SUMMARY: 31 researched · 26 to insert · 5 skipped as duplicates · 0 already imported · insert: 16 NEW / 10 REJECTED**

| ID | Name | Platform | Classification | Status | Decision | Reason | Matched record |
|---|---|---|---|---|---|---|---|
| OPP-01 | Pärty Times Kolkata🔝 | Facebook group | FREE PROMOTION ALLOWED | NEW | SKIP | Same URL | "Pärty Times (staff added)" — HTTPS://WWW.FACEBOOK.COM/groups/140341476340060/about/ (status posted) |
| OPP-02 | Google Business Profile (MonuRama Homestay) | Google Business Profile | FREE PROMOTION ALLOWED | NEW | SKIP | Same listing website | "Google Business Profile" — https://www.google.com/business/ (status approved) |
| OPP-03 | Justdial free listing | Directory | FREE PROMOTION ALLOWED | NEW | SKIP | Same listing website | "Justdial" — https://www.justdial.com/ (status new) |
| OPP-04 | VenueLook — List your venue | Directory | FREE PROMOTION ALLOWED | NEW | INSERT |  |  |
| OPP-05 | Bing Places for Business | Directory | FREE PROMOTION ALLOWED | NEW | SKIP | Same listing website | "Bing Places" — https://www.bingplaces.com/ (status reviewed) |
| OPP-06 | South Kolkata C/O BNS (সাউথ কলকাতা C/O BNS) | Facebook group | ADMIN APPROVAL REQUIRED | NEW | INSERT |  |  |
| OPP-07 | JADAVPUR BUSINESS GROUP | Facebook group | ADMIN APPROVAL REQUIRED | NEW | INSERT |  |  |
| OPP-08 | Kolkata Bits (@kolkatabits) | Instagram | ADMIN APPROVAL REQUIRED | NEW | INSERT |  |  |
| OPP-09 | Garia Baghajatin Santoshpur Jadavpur Mukundapur Nayabad Ajoynagar | Facebook group | RULES UNKNOWN | NEW | SKIP | Same URL | "Garia… group (staff added)" — https://m.facebook.com/groups/516111371841646/?ref=share (status reviewed) |
| OPP-10 | Jadavpur - Baghajatin - Garia Unity Group | Facebook group | RULES UNKNOWN | NEW | INSERT |  |  |
| OPP-11 | Mukundapur group | Facebook group | RULES UNKNOWN | NEW | INSERT |  |  |
| OPP-12 | আমাদের মুকুন্দপুর।। mukundapur group | Facebook group | RULES UNKNOWN | NEW | INSERT |  |  |
| OPP-13 | আমার Santoshpur Kolkata 75 | Facebook group | RULES UNKNOWN | NEW | INSERT |  |  |
| OPP-14 | KASBA KOLKATA❤ কসবা কোলকাতা ❤ | Facebook group | RULES UNKNOWN | NEW | INSERT |  |  |
| OPP-15 | Kolkata business group | Facebook group | RULES UNKNOWN | NEW | INSERT |  |  |
| OPP-16 | Kolkata Wedding Planner | Facebook group | RULES UNKNOWN | NEW | INSERT |  |  |
| OPP-17 | Kolkata Event Management | Facebook group | RULES UNKNOWN | NEW | INSERT |  |  |
| OPP-18 | Event Management Kolkata | Facebook group | RULES UNKNOWN | NEW | INSERT |  |  |
| OPP-19 | Tourism Kolkata | Facebook group | RULES UNKNOWN | NEW | INSERT |  |  |
| OPP-20 | WedMeGood vendor sign-up | Directory | RULES UNKNOWN | NEW | INSERT |  |  |
| OPP-21 | Kolkata (@kolkata) | Instagram | RULES UNKNOWN | NEW | INSERT |  |  |
| OPP-22 | MUKUNDAPUR CALCUTTA 700099 | Facebook group | NOT SUITABLE | REJECTED | INSERT |  |  |
| OPP-23 | SANTOSHPUR | Facebook group | NOT SUITABLE | REJECTED | INSERT |  |  |
| OPP-24 | SANTOSHPUR Jadavpur | Facebook group | NOT SUITABLE | REJECTED | INSERT |  |  |
| OPP-25 | Jadavpur Official ✅ | Facebook group | NOT SUITABLE | REJECTED | INSERT |  |  |
| OPP-26 | Amar Kasba Dhakuria Ballygunge Jadavpur | Facebook group | NOT SUITABLE | REJECTED | INSERT |  |  |
| OPP-27 | South Kolkata Group | Facebook group | NOT SUITABLE | REJECTED | INSERT |  |  |
| OPP-28 | Event management kolkata | Facebook group | NOT SUITABLE | REJECTED | INSERT |  |  |
| OPP-29 | JADAVPUR RENT PE | Facebook group | NOT SUITABLE | REJECTED | INSERT |  |  |
| OPP-30 | SOUTH KOLKATA , FLAT RENT, ROOM RENT | Facebook group | NOT SUITABLE | REJECTED | INSERT |  |  |
| OPP-31 | Kolkata Wedding Photographers✅ | Facebook group | NOT SUITABLE | REJECTED | INSERT |  |  |

## How duplicates are detected

1. **Same URL.** Case, http/https, `www.`/`m.`/`web.`/`mbasic.`, query string (`?ref=…`), trailing `/` and `/about` are ignored.
2. **Same Facebook group ID** (`facebook.com/groups/<id>/…`), whatever follows it in the link.
3. **Same listing website**, for directories only: Google Business Profile, Bing Places, Justdial, VenueLook, WedMeGood.

A skipped row's existing record is never changed. Its research stays in the workbook. It can be added to the existing record's **empty** research columns only with the optional, separately approved `04b`, which `92` undoes.

**Can't be detected automatically:** a Facebook group stored under its name-style link (`groups/mukundapurcalcutta`) and its number link are different IDs. Check the `INSERT` rows by eye against the existing list.
