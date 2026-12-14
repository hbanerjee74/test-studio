---
intent: 0d813b06-7492-4929-843f-87a2503f948f
---

# Verification: silver trip conformance and gold revenue marts

`verdict: verified` at `d5acfe1`: all six requirements carry evidence recomputed independently of the models, and every gate that could run at this commit passed; the merge-base holds no dbt project, so the weakening comparison has nothing to compare.

Superseded for HEAD: the design amendment at `0068a35`, and the review findings it answers, change
`int_taxi_trips` and both marts, so this verdict no longer describes the branch and a fresh verdict is
due once the amended slices are built. The revenue column keeps its `double` type: the retype proposed
in the review was withdrawn at the `breaking-contract` stop with the answer "abort".

## Coverage

| Item | Evidence | Expected from | Result | At |
| --- | --- | --- | --- | --- |
| `R-01` one shared trip column list and grain across both services | `select service_type, count(*) from silver.int_taxi_trips group by 1`; `information_schema.columns` for both staging views against the silver relation; `select distinct *` row comparison | bronze trip table counts profiled from the Domain before any model existed (34,049 / 681) | `pass` — 34,730 = 34,049 + 681; 33 columns, 0 of yellow's 19 and 0 of green's 20 absent from silver; 34,730 distinct rows, 0 duplicates | `d5acfe1` |
| `R-02` four lookups conformed by joins that drop and invent no trip | silver count and description nulls recomputed from bronze with the same key sets (`RatecodeID`/`rate_code_id`, `payment_type`, `VendorID`/`vendor_id`, `PULocationID`/`DOLocationID`) | bronze left-join profile: unmatched rate 379 yellow, null rate 1,517 yellow / 46 green, null payment 46 green, every other key matched 0 | `pass` — all 34,730 rows kept (no drop, no fan-out); `null_payment_desc` 46 and `null_rate_desc` 1,942 = 1,517 + 46 + 379, exactly the bronze null-plus-unmatched total; 0 null vendor / pickup zone / dropoff zone | `d5acfe1` |
| `R-03` revenue is `sum(total_amount)` with negatives kept | `sum`, `min(total_amount)` and the negative-row count in silver, plus both gold revenue sums | bronze `sum(total_amount)` 904,100.3699999871 + 15,400.249999999995 and negative counts 409 + 4 | `pass` — silver 919,500.6199999844 with 413 negative rows down to -208.5; daily 919,500.6199999994; monthly 904,100.3699999844 + 15,400.249999999995; all three agree at 2 dp (919,500.62), the tails differing only in the last float digits | `d5acfe1` |
| `R-04` daily zone mart at date × pickup zone, pooled | row count, date span, zone count, revenue, trip-count and coverage sums, null-zone counts and the grain test on the built mart | bronze daily rollup profiled from the Domain (909 rows, 7 dates) | `pass` — 909 rows over 7 dates and 203 zones; revenue 919,500.6199999994; 34,730 trips; coverage 33,167; 0 null zone key, name or borough; 0 duplicate (`pickup_date`, `pickup_location_id`) | `d5acfe1` |
| `R-05` monthly service-type mart with completeness marker | the mart's two rows, its grain test and the completeness marker | bronze monthly rollup (904,100.37 / 15,400.25; 34,049 / 681) | `pass` — 2 rows at `2024-01-01`: yellow 34,049 / 904,100.3699999844 / coverage 32,532, green 681 / 15,400.249999999995 / coverage 635; `is_complete_period` false on both, matching the 7-day window; 0 duplicate (`month_start`, `service_type`) | `d5acfe1` |
| `R-06` gold built from silver by aggregation alone | both gold revenue sums, the marts' `min`/`max` date and the monthly trip counts | the silver totals (34,730 trips, 919,500.6199999844, `2024-01-08`..`2024-01-14`) | `pass` — daily 34,730 trips / 919,500.6199999994; monthly 34,049 + 681 = 34,730 / 919,500.6199999844; both marts span `2024-01-08`..`2024-01-14`, equal to silver | `d5acfe1` |

## Gate results

| Gate | Command | Exit | Outcome | At |
| --- | --- | --- | --- | --- |
| S-01 `project-config` | `python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/vdbt.py parse` | 0 | `RAN dbt parse → dev: dbt exited 0`; manifest holds 6 `bronze` sources and 0 models; `generate_schema_name` registered. Warning listed: 3 unused configuration paths (`models.transformation.staging`, `.intermediate`, `.marts`) because no model exists yet — expected at this slice. | `d22ddeb` |
| S-02 `stg_yellow_tripdata` | `python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/vdbt.py build --model stg_yellow_tripdata` | 0 | `CHECKED dbt build → dev: destination ok, readback ok, results {'pass': 9, 'success': 1}`; `Done. PASS=10 WARN=0 ERROR=0`; `DESTINATION_OK` in `ephm_…-0d813b06`. Two unused-config-path warnings (`marts`, `intermediate`) remain until their slices. | `2a9c31d` |
| S-03 `stg_green_tripdata` | `python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/vdbt.py build --model stg_green_tripdata` | 0 | `CHECKED dbt build → dev: destination ok, readback ok, results {'pass': 9, 'success': 1}`; `Done. PASS=10 WARN=0 ERROR=0`; `DESTINATION_OK`. | `70de28a` |
| S-04 `four lookup staging models` | `python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/vdbt.py build --select stg_taxi_zone_lookup stg_payment_type_ref stg_rate_code_ref stg_vendor_ref` | 0 | `CHECKED dbt build → dev: destination ok, readback ok, results {'pass': 12, 'success': 4}`; `Done. PASS=16 WARN=0 ERROR=0 SKIP=0`; `DESTINATION_OK: 4 built relation(s)` in `ephm_…-0d813b06`; built counts 265 / 7 / 6 / 4. `vdrun current --at 9b0f9a4 --target origin/main` → `CURRENT`, exit 0. | `9b0f9a4` |
| S-08 `base manifest at the merge-base` | `python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/diff_manifest_contract.py --materialize d9ff16a844c6 transformation .agents_tmp/exec/base-manifest.json --deps` | 2 | **Missing evidence, not a pass.** `{"error": "materialize d9ff16a844c6 failed: project dir 'transformation' does not exist at revision 'd9ff16a844c6'"}`; `git ls-tree d9ff16a844c6` holds only `README.md` and `sample_data.csv`. Per `contracts.md` an unproducible base manifest makes the contract diff invalid, never compatible, and a model that looks new is no evidence of compatibility: nothing is promoted on that strength and the diff step halts here. | `9527900` |
| S-08 `contract build, nine touched models` | `python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/vdbt.py build --select "stg_yellow_tripdata stg_green_tripdata stg_taxi_zone_lookup stg_payment_type_ref stg_rate_code_ref stg_vendor_ref int_taxi_trips fct_taxi_trips_daily_zone fct_taxi_trips_monthly_service"` | 0 | `CHECKED dbt build → dev: destination ok, readback ok, results {'pass': 61, 'success': 9}`; `Done. PASS=70 WARN=0 ERROR=0 SKIP=0`; 0 `contract violation` lines; `DESTINATION_OK: 9 built relation(s)`; invocation `933f3410-0413-480f-ba70-4c53b2b4cc1f`. Manifest shows all nine models with explicit `access` — `public` + `enforced: true` on the two gold marts, `protected` on the six staging models and `int_taxi_trips`. | `9527900` |
| S-08 `destination` | `python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/assert_dbt_destination.py` | 0 | `DESTINATION_OK: 9 built relation(s) landed in the sandbox ephm_…-0d813b06`. | `9527900` |
| S-08 `read-back` | `python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/assert_readback_tables.py` | 0 | `READBACK_OK: not applicable — duckdb_local reads views`. | `9527900` |
| S-09 `silver conformance amendment` | `python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/vdbt.py build --select "stg_payment_type_ref int_taxi_trips"` | 0 | `CHECKED dbt build → dev: destination ok, readback ok, results {'pass': 19, 'success': 2}`; `Done. PASS=21 WARN=0 ERROR=0 SKIP=0 NO-OP=0 REUSED=0 TOTAL=21`; `DESTINATION_OK: 2 built relation(s)` in `ephm_…-0d813b06`; invocation `413583f7-796c-48f0-895f-6461a4d06eec`. `vdrun current --at a1b9cfb --record …` → `CURRENT`, exit 0. Log `.agents_tmp/exec/s09-build.log`. | `a1b9cfb` |
| Verification `build` at HEAD | `python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/vdbt.py build` (all nine models) | 0 | `RAN dbt build → dev: dbt exited 0`; `Done. PASS=70 WARN=0 ERROR=0 SKIP=0 NO-OP=0 REUSED=0 TOTAL=70`; `DESTINATION_OK: 9 built relation(s) landed in the sandbox ephm_…-0d813b06`; `READBACK_OK: not applicable — duckdb_local reads views`; `dbt check` results `{'pass': 61, 'success': 9}`, invocation `1cff0ad9-a2ff-425e-8f2a-f05862b8577c`. Log `.agents_tmp/exec/verify-build-head.log`. | `d5acfe1` |

## Discovery

- The repository has no `AGENTS.md`; it needs onboarding, which seeds the Domain's conventions (raised in the plan
  and told to the user at S-01).

## Ship

- Currency: `python …/vdrun.py current --at d5acfe1 --target origin/main --record intents/vd8990-work-vd8990-6644742a-0d813b06` → `CURRENT`, exit 0, head `287bc03`; re-run at the commit that records the approval.
- Kind steps: the transformation playbook's `## Ship` writes nothing — the contracts were promoted in `S-08` and
  checked under `## Gate results`.
- `domain sweep: nothing new` — the repository holds no `CONTEXT.md`, glossary or ADR directory and
  `.openhands/memory/` is empty, so there is no records surface a term or decision could be added to; the missing
  onboarding is recorded above.
- Notices carried to the ship stop: Domain CI is not installed (`.workflow/ci-config.yml` and
  `.github/workflows/vibedata-ci.yml` both missing, `/install-ci`); local git hooks are not installed
  (`check-hooks` exit 6), so this push ran without the local secret scan and lint and the CI `sql-lint` check is the
  only SQLFluff check.
- Ship stop: `stop-ship: approved` with the words "approve", recorded at `1db17e0`; currency re-checked at that
  commit → `{"status": "ok", "at": "1db17e0", "current": true, "moved": [], "exit": 0}`.
- Pull request: https://github.com/hbanerjee74/test-studio/pull/2 — `gh pr view 2 --json number,url,state,headRefName,baseRefName`
  returned `state: OPEN`, `headRefName: intent/vd8990-work-vd8990-6644742a-0d813b06`, `baseRefName: main`, exit 0.
  Target resolved and fetched as `origin/main` = `d9ff16a844c6ec0dd134927cc024c592ceac916f`; `gh pr list --head
  intent/vd8990-work-vd8990-6644742a-0d813b06 --state open` returned `[]` before creation, so the PR is new rather
  than reused.

## Execution evidence

### S-01 — dbt project config (prefactoring)

- Artifact: `transformation/dbt_project.yml`, `transformation/macros/generate_schema_name.sql` (verbatim copy,
  `diff` clean against the DuckDB family template), `transformation/models/sources.yml`, `.gitignore` (written by
  `ensure_gitignore.py --capability dbt`, exit 0, reported `updated .gitignore for runtime, dbt`).
- Check: `vdbt parse` exit 0 at `d22ddeb`; see Gate results.
- Raised: none.
- Limits: no model exists, so no data test was run and none is reported green; the three unused-config-path
  warnings are listed above and clear once the first model in each folder exists.
### S-02 — `stg_yellow_tripdata` (tracer bullet)

- Artifact: `transformation/models/staging/stg_yellow_tripdata.sql`, `stg_yellow_tripdata.yml`.
- Design: D-02, D-07; 1:1 with `bronze.yellow_tripdata`, `source()` only, every expression cast, every
  column described.
- Check: `vdbt compile --select stg_yellow_tripdata` exit 0 (resolved to the sandbox
  `bronze.yellow_tripdata`); `vdbt build --model stg_yellow_tripdata` `CHECKED`, exit 0;
  `Done. PASS=10 WARN=0 ERROR=0 SKIP=0` (1 unit test + 8 `not_null` generic tests + 1 view).
- Acceptance: `select count(*) from silver.stg_yellow_tripdata` = 34,049; 3 vendors;
  `min(pickup_at)` = `2024-01-08T00:00:26`, `max(pickup_at)` = `2024-01-14T23:58:58`.
- Raised: none (the two unused-config-path warnings are the not-yet-built `marts`/`intermediate`
  folders).
- Limits: none for this slice.

### S-03 — `stg_green_tripdata`

- Artifact: `transformation/models/staging/stg_green_tripdata.sql`, `stg_green_tripdata.yml` (`70de28a`).
- Design: D-02, D-07; 1:1 with `bronze.green_tripdata`, `source()` only, every expression cast.
- Check: `vdbt build --model stg_green_tripdata` `CHECKED`, exit 0; `Done. PASS=10 WARN=0 ERROR=0`
  (1 unit test + 8 `not_null` generic tests + 1 view).
- Acceptance: `select count(*)` = 681, `min(pickup_at)` = `2024-01-08T01:50:57`, `max(pickup_at)` =
  `2024-01-14T23:55:14`; `information_schema.columns` matches S-02 name-for-name and type-for-type on
  the 15 shared columns and the closing `improvement_surcharge`/`total_amount`/`congestion_surcharge`,
  plus `ehail_fee` (DOUBLE) and `trip_type` (BIGINT). Green carries no `airport_fee`: the source has
  no such column and S-05 null-fills it, as its plan states.
- Raised: none.
- Limits: `not_null` on `trip_type` is not asserted — 46 source rows leave it blank.

### S-04 — the four lookup staging models

- Artifact: `stg_taxi_zone_lookup.{sql,yml}`, `stg_payment_type_ref.{sql,yml}`,
  `stg_rate_code_ref.{sql,yml}`, `stg_vendor_ref.{sql,yml}` (`9b0f9a4`).
- Design: D-01, D-04, D-07; 1:1 with `bronze.taxi_zone_lookup` / `payment_type_ref` /
  `rate_code_ref` / `vendor_ref`, `source()` only, every expression cast (the two code lookups
  widen INTEGER→BIGINT to match the trip codes).
- Check: `vdbt build --select` over the four models `CHECKED`, exit 0; `Done. PASS=16 WARN=0 ERROR=0
  SKIP=0` (4 unit tests + 8 `unique`/`not_null` key tests + 4 views); `DESTINATION_OK`.
- Acceptance: built counts `stg_taxi_zone_lookup` 265, `stg_payment_type_ref` 7,
  `stg_rate_code_ref` 6, `stg_vendor_ref` 4 — equal to the bronze lookup profile, with the key
  `unique`/`not_null` tests passing.
- Raised: none.
- Limits: none for this slice.

### S-05 — `int_taxi_trips`

- Artifact: `transformation/models/intermediate/int_taxi_trips.sql`, `int_taxi_trips.yml`,
  `transformation/tests/assert_int_taxi_trips_population.sql`.
- Design: D-03, D-04, D-05, D-07; `union all` of the two staging models with the literal
  `service_type`, `cast(pickup_at as date)`/`cast(dropoff_at as date)` for the dates, yellow
  `trip_type` null-filled, `airport_fee` NULL on green and `ehail_fee` NULL on yellow; left joins only
  (zone lookup twice, payment/rate/vendor once each), no filter, no `coalesce` of a missing
  description, no surrogate key.
- Check: `vdbt build --model int_taxi_trips` `CHECKED`, exit 0; `dbt` exited 0;
  `Done. PASS=52 WARN=0 ERROR=0 SKIP=0 NO-OP=0 REUSED=0 TOTAL=52` (4 unit tests, 35 data tests
  including `assert_int_taxi_trips_population`, 7 views); `DESTINATION_OK`, `READBACK_OK` (views).
- Acceptance (`R-01`, `R-02`, `R-03`), one query over `silver.int_taxi_trips`:
  `total_rows` 34,730 = `yellow_rows` 34,049 + `green_rows` 681; `null_vendor_name` 0,
  `null_pickup_zone` 0, `null_dropoff_zone` 0; `null_payment_desc` 46, `null_rate_desc` 1,942
  (1,896 yellow + 46 green); `negative_total_rows` 413 with `min_total_amount` -208.5;
  `passenger_count_non_null` 33,167; `min_pickup_date` `2024-01-08`, `max_pickup_date` `2024-01-14`.
- Acceptance: `information_schema.columns` returns 33 columns — every S-02/S-03 name on one shared
  list plus `pickup_date`/`dropoff_date` (DATE) and the six lookup descriptions, with the
  lookup-widened codes as BIGINT.
- Raised: none.
- Limits: `access: protected` is set (S-08 completes the contract slice); no uniqueness contract, per
  D-05 — grain is proven by the conservation test rather than a key.

### S-06 — `fct_taxi_trips_daily_zone`

- Artifact: `transformation/models/marts/fct_taxi_trips_daily_zone.sql`,
  `fct_taxi_trips_daily_zone.yml`,
  `transformation/tests/assert_fct_taxi_trips_daily_zone_grain_unique.sql`.
- Design: D-08, D-11, D-12, D-13; reads `ref('int_taxi_trips')` only, groups by `pickup_date` and
  `pickup_location_id` with both services pooled, takes `revenue` as `sum(total_amount)` including
  negatives and `trips_with_passenger_count` as `count(passenger_count)`, and takes the zone
  attributes from the conformed silver columns. `materialized: table`, `+schema: gold`,
  `access: public`, `contract: { enforced: true }`, a `data_type` on all seven columns, and no zero row
  for a date/zone without trips.
- Check: `vdbt build --model fct_taxi_trips_daily_zone` `CHECKED`, exit 0; `dbt` exited 0;
  `Done. PASS=60 WARN=0 ERROR=0 SKIP=0 NO-OP=0 REUSED=0 TOTAL=60` (11 unit tests, 41 data tests,
  1 table model, 7 view models); `DESTINATION_OK`.
- Acceptance (`R-04`, `R-06`): `row_count` 909 over `date_count` 7 — the profiled daily-zone grain;
  `total_revenue` 919,500.62; `passenger_coverage` 33,167; `total_trips` 34,730 (conservation against
  S-05); `null_zone_key` 0 and `null_zone_name` 0; `min_pickup_date` `2024-01-08`,
  `max_pickup_date` `2024-01-14`. The singular grain test found no duplicate
  (`pickup_date`, `pickup_location_id`).
- Raised: none.
- Limits: `pickup_zone`/`pickup_borough` are descriptions and carry no `not_null`, as planned — they
  are checked in acceptance instead (0 null zone names).

### S-07 — `fct_taxi_trips_monthly_service`

- Artifact: `transformation/models/marts/fct_taxi_trips_monthly_service.sql`,
  `fct_taxi_trips_monthly_service.yml`,
  `transformation/tests/assert_fct_taxi_trips_monthly_service_grain_unique.sql`.
- Design: D-09, D-10, D-11, D-12, D-13; reads `ref('int_taxi_trips')` only, groups by `month_start`
  and `service_type`, takes `month_start` as `cast(date_trunc('month', pickup_date) as date)` because
  `date_trunc` returns `TIMESTAMP` on DuckDB, computes `is_complete_period` from the silver window's
  `min(pickup_date)`/`max(pickup_date)` against `last_day(month_start)`, and takes `revenue` as
  `sum(total_amount)` including negatives with `trips_with_passenger_count` as `count(passenger_count)`.
  `materialized: table`, `+schema: gold`, `access: public`, `contract: { enforced: true }`, a
  `data_type` on all six columns.
- Check: `vdbt build --model fct_taxi_trips_monthly_service` `CHECKED`, exit 0; `dbt` exited 0;
  `Done. PASS=62 WARN=0 ERROR=0 SKIP=0 NO-OP=0 REUSED=0 TOTAL=62` (12 unit tests, 42 data tests,
  1 table model, 7 view models); `DESTINATION_OK`; `dbt check` results `{'pass': 54, 'success': 8}`,
  invocation `6951bceb-af59-4642-bb00-c55f1ede213c`. Both D-10 branches pass:
  `fct_taxi_trips_monthly_service_marks_partial_month_incomplete` and
  `..._marks_full_month_complete`.
- Acceptance (`R-05`, `R-06`): 2 rows, 1 `month_start` (`2024-01-01`), 2 `service_type` values —
  yellow `trip_count` 34,049 / `revenue` 904,100.37 / coverage 32,532; green `trip_count` 681 /
  `revenue` 15,400.25 / coverage 635; `is_complete_period` false on both, so the 7-day window
  (`2024-01-08`..`2024-01-14`) is marked incomplete as planned. `sum(trip_count)` 34,730 and
  `sum(revenue)` 919,500.62 reconcile to S-05's population and to S-06's pooled daily revenue;
  `sum(trips_with_passenger_count)` 33,167 equals S-06's coverage; `null_grain` 0. The singular grain
  test found no duplicate (`month_start`, `service_type`).
- Raised: none.
- Limits: `revenue` is a DOUBLE sum, so the stored values are 904,100.3699999844 and
  15,400.249999999995 rather than exact decimals; the acceptance figures above are those values
  rounded to 2 dp. Equal to, not merely near, the S-06 total at that precision.

### S-08 — contracts across the nine touched models

- Artifact: the properties YAML of `stg_yellow_tripdata`, `stg_green_tripdata`,
  `stg_taxi_zone_lookup`, `stg_payment_type_ref`, `stg_rate_code_ref`, `stg_vendor_ref`,
  `int_taxi_trips`, `fct_taxi_trips_daily_zone` and `fct_taxi_trips_monthly_service`. No SQL changed.
- Design: D-06, D-13; procedure
  `_shared/playbooks/kinds/transformation/references/contracts.md`.
- Change: the six staging models gained `config: access: protected`, which they lacked while still
  declaring a `data_type` per column. `int_taxi_trips` already carried `protected`; both gold marts
  already carried `public` with `contract: { enforced: true }` and a `data_type` on every column, so
  no promotion was needed and none was made.
- `data_type` derivation: `information_schema.columns` for both gold relations returns 7 and 6
  columns, `DATE`/`BIGINT`/`VARCHAR`/`DOUBLE` and `DATE`/`VARCHAR`/`BIGINT`/`DOUBLE`/`BOOLEAN`
  respectively — each one matching the `data_type` its YAML declares, so the YAML side needed no
  correction and no work returned to S-06/S-07.
- Check: the base manifest could not be materialised at the merge-base
  `d9ff16a844c6` (exit 2, `project dir 'transformation' does not exist at revision`), so the
  contract diff is invalid rather than compatible and the diff step halts with that missing evidence
  in `## Gate results`. The contract build of the nine models then reported `PASS=70 WARN=0
  ERROR=0`, 0 `contract violation` lines, and `CHECKED`; `assert_dbt_destination.py` and
  `assert_readback_tables.py` each exited 0 as their own commands.
- Acceptance: every touched model's `access:` is explicit in the compiled manifest (2 `public` +
  `enforced`, 7 `protected`); each mart column has a `data_type` matching the built relation; the
  contract build reports no violation; both assertion commands exit 0.
- Raised: the missing base manifest is recorded as missing evidence, not as `not applicable` and not
  as a pass.
- Limits: with no base project at the merge-base, no breaking-or-compatible verdict on the shape is
  available from the manifest; the models are new in this Intent, and that is not evidence of
  compatibility.

### S-09 — silver conformance amendment

- Artifact: `transformation/models/staging/stg_payment_type_ref.sql` and `stg_payment_type_ref.yml`,
  `transformation/models/intermediate/int_taxi_trips.sql` and `int_taxi_trips.yml`,
  `transformation/tests/assert_int_taxi_trips_population.sql` (rewritten) and the new
  `transformation/tests/assert_int_taxi_trips_no_exact_duplicates.sql`. No mart changed.
- Design: D-17, D-18, D-19, D-20; D-02 and D-05 as amended by them.
- Change: the payment code is renamed to `payment_type_id` once, at the union in `int_taxi_trips`
  (both service selects and the final projection), and `stg_payment_type_ref` publishes its key under
  the same name, so the lookup join reads `on t.payment_type_id = p.payment_type_id` after the `trips`
  CTE's rename. `stg_yellow_tripdata` and `stg_green_tripdata` keep the source-aligned
  `payment_type`, as D-17 requires; `payment_type_desc` is unchanged. The model description states
  that the source publishes no natural trip key and assumes a record unique per row, and
  `assert_int_taxi_trips_no_exact_duplicates.sql` groups over the built relation's whole column list
  and returns any row repeated more than once — no surrogate key is added. `pickup_date` and
  `dropoff_date` are described as the local wall-clock calendar date of the naive timestamp (New York
  local time), with no offset stored and no conversion applied. The population test now reads each
  service's `count(*)` and `sum(total_amount)` from that service's own staging model and full-outer
  joins it to the same aggregate over `int_taxi_trips` by `service_type`, failing on a count mismatch
  or on a revenue difference over 0.005, so a swapped service or one service's loss masked by the
  other fails here.
- Plan correction: the slice's constraint line originally read `on t.payment_type = p.payment_type_id`,
  which contradicted its own preceding clause and D-17's rename-at-the-union; corrected in `plan.md`
  to the join the model builds.
- Check: `vdbt build --select "stg_payment_type_ref int_taxi_trips"` exit 0, `dbt` exited 0,
  `Done. PASS=21 WARN=0 ERROR=0 SKIP=0 NO-OP=0 REUSED=0 TOTAL=21` (14 data tests, 5 unit tests,
  2 view models), `DESTINATION_OK: 2 built relation(s)`, `dbt check` results `{'pass': 19,
  'success': 2}`, invocation `413583f7-796c-48f0-895f-6461a4d06eec`. The five unit tests —
  `stg_payment_type_ref_renames_and_casts` and the four `int_taxi_trips` tests — pass against the new
  key, as do the two singular tests.
- Acceptance (`R-01`, `R-02`), recomputed in the sandbox: 34,730 rows — 34,049 yellow / 681 green —
  each service's count and 2-dp revenue equal to its own staging model (yellow 34,049 /
  904,100.37, green 681 / 15,400.25; `matches: true` on both rows); the duplicate guard returns 0
  groups and 0 rows; `information_schema.columns` shows `payment_type_id` BIGINT and
  `payment_type_desc` VARCHAR on both relations with no `payment_type` column; payment-description
  nulls 46 (all green), rate-description nulls 1,942 (1,896 yellow + 46 green), negative rows 413
  (409 yellow + 4 green).
- Raised: none.
- Limits: revenue is compared at two decimal places because `total_amount` and the `double` sum carry
  a float tail; the null counts above are the silver relation's, not a re-derivation from bronze, and
  the bronze-side reconciliation is the `verifying` pass's coverage evidence.
