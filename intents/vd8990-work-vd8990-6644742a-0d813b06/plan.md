---
intent: 0d813b06-7492-4929-843f-87a2503f948f
kinds: [transformation]
---

# Plan: silver trip conformance and gold revenue marts

## Basis

- Requirement `7b3574e` — `R-01`..`R-06`; frontmatter `stop-design: approved` (words "approve"),
  `stop-breaking-contract: rejected` (words "abort"), `stop-ship: approved`.
- Design `design/silver.md` (D-01..D-07, amended by D-17..D-20) and `design/gold.md` (D-08..D-13,
  amended by D-15, D-16 and D-21, with D-14 aborted); the amendment is recorded at `0068a35` and
  reconciled with the user's answers at `8340dc0` and `1b593dd`.
- `vdrun dbt baseline` at this commit: `published: false`, `manifests: none` — this platform publishes
  no production manifest and reports no `build_sha`, so the slice list carries no `Baseline build_sha:`.
- `vdrun orch report coverage --planned <the nine models>`: refused `ORCHESTRATION_UNSUPPORTED` (this
  Domain's Orchestrator is `none`, exit 3). The playbook says to skip the step where it refuses, so no
  orchestration slice is added.
- `vdrun schema resolve` re-run at this commit resolves all three folders from the design records:
  `models/staging` → `silver`, `models/intermediate` → `silver`, `models/marts` → `gold`, each
  `status: ok`, `rule: recorded`, exit 0. The earlier `SCHEMA_NOT_RECORDED` halt is cleared.
- The sandbox (`lakehouse_schema` target `ephemeral`, `schemaName: bronze`) holds all six bronze
  relations as `BASE TABLE`, so `source('bronze', …)` resolves inside the Intent's sandbox.
- No `AGENTS.md` at the repo root (confirmed absent) and no Domain test-convention skill in the Intent's
  skill list. The
  tests each slice lists below therefore come from `generating-dbt-model`'s
  `references/authoring-and-tests.md` (unit test per meaningful branch; data tests from the keys and
  control columns where no contract generates them) and from the design decisions, and each is named by
  file and test name in its slice.
- Bronze inventory at `domain` (`information_schema.columns`, schema `bronze`): `yellow_tripdata`
  (23 cols), `green_tripdata` (24), `taxi_zone_lookup` (7), `payment_type_ref` (2), `rate_code_ref` (2),
  `vendor_ref` (2). Row counts, date window, lookup cardinalities and null populations are the ones
  recorded in the Requirement's `## Ask`.
- `dbt` is 1.12.5 on dbt-duckdb 1.11.0, read from `/opt/vd-shims/dbt --version` at this commit.
- Neither `vdbt` nor `vdrun` is on the shell PATH. In every slice below, `vdbt` is
  `python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/vdbt.py` and `vdrun` is
  `python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/vdrun.py`, as the owning
  skill substitutes `$SKILL_DIR`.

## Decisions taken while planning

- **Service-only measures are carried, not dropped.** `R-01` asks one shared column list "carrying the
  trip measures" and D-03 null-fills the green-only `trip_type` for yellow. Default taken: the union
  also carries yellow's `airport_fee` and green's `ehail_fee`, NULL-filled on the service that lacks
  them, so the relation carries every measure of both services. No mart reads those two columns.
- **Location ids are `BIGINT`.** Yellow/green `PULocationID`/`DOLocationID` are `INTEGER` and
  `taxi_zone_lookup.LocationID` is `BIGINT`; widening the trip ids to `BIGINT` joins without narrowing
  the lookup. `vendor_id` stays `INTEGER` (all three sides agree); `payment_type` and `rate_code_id`
  widen to `BIGINT` to match the lookup build.
- **Composite grains are proven by singular tests, not a package.** The marts' grains are two-column;
  dbt's `unique` takes one column and a `dbt_utils` dependency is a package the project does not have.
  `layer-roles.md` § Gold allows the author to add a test for a composite key, so each mart gets a
  singular grain test.
- **No `relationships` test on the code columns.** `R-02` requires a trip whose code has no lookup entry
  to survive with a NULL description; a `relationships` test would fail exactly that case. The design's
  rule is tested through the intermediate unit tests instead.
- **Completeness marker name:** `is_complete_period` (D-09 names the marker but not its column).
- **Ingestion audit columns are not carried.** `filename`, `_load_id`, `_source_file` and `_loaded_at`
  are ingestion metadata, not trip measures; `filename` exists only on the two trip tables and the
  `_*` columns repeat on every bronze relation. Staging selects the business columns only (D-02's
  vocabulary plus the lookup attributes), so the union stays one trip column list. No requirement names
  them.
- **`not_null` follows D-13, not the profile.** D-13 sets `not_null` on the grain and count columns. A
  descriptive column such as `pickup_zone` is not a grain or count column, and R-02 requires a trip
  whose code has no lookup entry to survive with a NULL description — so `pickup_zone` is excluded from
  the generic `not_null` list. Its zero NULLs in this window is an acceptance check on the built
  relation, not an enforced constraint.
- **`access: public` needs no group.** On dbt 1.12.5 the parser only refuses public access on an
  ephemeral model (`dbt/parser/manifest.py` `check_valid_access_property`), so the two marts can be
  `public` with an enforced contract and no `groups:` entry.
- **Branch docs.** Every model slice refreshes branch docs after its successful materializing build per
  `authoring-and-tests.md` § Docs site (`vdbt docs generate --static`, then copy onto
  `/data/ephm_dbt_docs/static_index.html`); a failure is recorded `DOCS_GENERATE_FAILED` and does not
  change the slice's verdict.
- **The amendment adds slices S-09..S-12 rather than rewriting S-05..S-08.** The finished slices keep
  their decisions and evidence as written. The approved amendment changes two silver models
  (`stg_payment_type_ref`, `int_taxi_trips`), one mart's SQL (`fct_taxi_trips_monthly_service`) and the
  other's tests (`fct_taxi_trips_daily_zone`), then re-promotes the contracts. `R-01`..`R-06` keep
  their text, so no slice is reopened under a new `R-NN`; each new slice carries a `Reason:` line
  naming the design decisions that put it there.
- **Revenue stays `double` and every check reads it at two decimal places.** D-14's retype to
  `decimal(18,2)` is aborted and D-21 restores the published `double`, so an acceptance check that
  compares revenue uses `round(…, 2)` or a 0.01 tolerance rather than float equality — the binary tail
  the review found is accepted, not asserted away.

## Slices

### S-01 — dbt project config (prefactoring)

- **Serves:** `R-01` (it is the only path from `bronze` to a built relation).
- **Owning skill:** `generating-dbt-model` (`artifact-kinds.md` § `project-config`).
- **Design:** none; `generating-dbt-model` `references/artifact-kinds.md` § Project config and the
  DuckDB `## Project config` delta.
- **Blocked by:** none.
- **Writes:** `transformation/dbt_project.yml`, `transformation/macros/generate_schema_name.sql`
  (copied verbatim from
  `_shared/platforms/_family/duckdb/templates/generate_schema_name.sql`),
  `transformation/models/sources.yml` (from the DuckDB `templates/sources.yml`), and the repo
  `.gitignore` written only by `python "$SKILL_DIR/../../scripts/ensure_gitignore.py" --capability dbt`
  (staged in the same commit when it reports a change).
- **Names later slices rely on:** project name `transformation`; source name `bronze` with tables
  `yellow_tripdata`, `green_tripdata`, `taxi_zone_lookup`, `payment_type_ref`, `rate_code_ref`,
  `vendor_ref`; folder schemas `staging`→`silver`, `intermediate`→`silver`, `marts`→`gold`; default
  materializations `view` (silver) and `table` (marts).
- **Constraints copied onto this slice:**
  - `profile: "{{ env_var('DBT_PROFILE_NAME', 'default') }}"` — the Intent's `DBT_PROFILE_NAME` is
    `dbt_duckdb_local`.
  - `generate_schema_name.sql` verbatim, so `+schema: silver` lands in `silver` and not
    `main_silver`; without it dbt joins target and custom schema.
  - `models/sources.yml` names `schema: bronze` and no `database`/`catalog` key.
  - D-06: staging and intermediate `view`, marts `table`.
  - `+schema` is set per folder under `models:` → `transformation:` in `dbt_project.yml`, never on a
    model (the `vdrun schema resolve` `next` line says so).
  - Writes go only to `VD_EPHM_DUCKDB_LOCAL_PATH`; never create a DuckDB file.
  - No `packages.yml`: no dependency is needed, which avoids `DBT_DEPS_REQUIRED` in a fresh session.
  - The repo has no `AGENTS.md`: tell the user the repository needs onboarding (it seeds the Domain's
    conventions) and continue.
- **Tests:** none (no model); `project-config` compiles only.
- **Check:** `vdbt parse` — completion evidence for a `project-config` slice; no data test is run and
  none is reported green.
- **Acceptance:** parse resolves six `bronze` sources and zero models; every later slice can address
  `source('bronze', …)`.
- **Commit:** config, macro, sources and `.gitignore` in one commit.
- **Status:** done — `vdbt parse` exit 0 at `d22ddeb` (6 sources, 0 models); evidence filed in
  `verification.md`.

### S-02 — `stg_yellow_tripdata` (tracer bullet)

- **Serves:** `R-01`.
- **Owning skill:** `generating-dbt-model`.
- **Design:** D-02, D-07. `R-01` acceptance for the shared vocabulary is completed by S-03 and S-05.
- **Blocked by:** S-01.
- **Writes:** `transformation/models/staging/stg_yellow_tripdata.sql` and
  `transformation/models/staging/stg_yellow_tripdata.yml`.
- **Names later slices rely on:** columns `vendor_id`, `pickup_at`, `dropoff_at`, `passenger_count`,
  `trip_distance`, `rate_code_id`, `store_and_fwd_flag`, `pickup_location_id`, `dropoff_location_id`,
  `payment_type`, `fare_amount`, `extra`, `mta_tax`, `tip_amount`, `tolls_amount`,
  `improvement_surcharge`, `total_amount`, `congestion_surcharge`, `airport_fee`; source
  `source('bronze', 'yellow_tripdata')`.
- **Constraints copied onto this slice:**
  - Staging is 1:1 with the bronze table and reads `source()` only — no join, no filter, no aggregate
    (`layer-roles.md` § Silver).
  - Every output expression is cast to its declared type (`R-01`, DuckDB dialect note).
  - `materialized: view` and `+schema: silver` come from S-01; run
    `vdrun schema resolve transformation/models/staging` first and act on its code (must report
    `silver`; it is recorded).
  - Every model and column has a non-empty `description`.
- **Tests (by file and name):**
  - `stg_yellow_tripdata.yml` unit test `stg_yellow_tripdata_renames_casts_and_keeps_nulls` — two given
    source rows (one fully populated, one with NULL `payment_type`, `RatecodeID`, `passenger_count`),
    expected rows renamed and cast.
  - `stg_yellow_tripdata.yml` generic `not_null`: `vendor_id`, `pickup_at`, `dropoff_at`,
    `pickup_location_id`, `dropoff_location_id`, `total_amount`, `trip_distance`, `fare_amount`
    (profiled zero NULLs).
- **Check:** `vdbt build --model stg_yellow_tripdata`.
- **Acceptance:** the build is `CHECKED` and every test passes; `select count(*)` from the built view
  is 34,049.
- **Commit:** SQL, YAML and tests together.
- **Status:** done — `vdbt build --model stg_yellow_tripdata` `CHECKED` (PASS=10, 8 data tests + 1
  unit test); `select count(*)` = 34,049 at `2024-01-08`..`2024-01-14`; evidence filed in
  `verification.md`.

### S-03 — `stg_green_tripdata`

- **Serves:** `R-01`, and the green side of `R-02`.
- **Owning skill:** `generating-dbt-model`.
- **Design:** D-02, D-07.
- **Blocked by:** S-01.
- **Writes:** `transformation/models/staging/stg_green_tripdata.sql` and
  `stg_green_tripdata.yml`.
- **Names later slices rely on:** the S-02 vocabulary plus `ehail_fee` and `trip_type`; source
  `source('bronze', 'green_tripdata')`.
- **Constraints copied onto this slice:** as S-02, plus green's `lpep_*` timestamps map to the same
  `pickup_at`/`dropoff_at` names and every expression is cast.
- **Tests (by file and name):**
  - `stg_green_tripdata.yml` unit test `stg_green_tripdata_renames_casts_and_keeps_nulls` — two rows,
    one with NULL `payment_type`/`RatecodeID` (46 rows in the source).
  - `stg_green_tripdata.yml` generic `not_null`: `vendor_id`, `pickup_at`, `dropoff_at`,
    `pickup_location_id`, `dropoff_location_id`, `total_amount`, `trip_distance`, `fare_amount`.
- **Check:** `vdbt build --model stg_green_tripdata`.
- **Acceptance:** the build is `CHECKED`; `select count(*)` is 681; the column names and types are the
  S-02 names plus `ehail_fee`/`trip_type`.
- **Commit:** as S-02.
- **Status:** done — `vdbt build --model stg_green_tripdata` `CHECKED` (PASS=10); `select count(*)` =
  681 at `2024-01-08`..`2024-01-14`; columns 1–15 and 17–18 match S-02 name and type, plus
  `ehail_fee`/`trip_type` and no `airport_fee` (green source has none; null-filled in S-05).

### S-04 — the four lookup staging models (close group)

- **Serves:** `R-02` (conformed lookups), with `R-01` for their grain.
- **Owning skill:** `generating-dbt-model`.
- **Design:** D-01, D-04, D-07.
- **Blocked by:** S-01.
- **Writes:** `transformation/models/staging/stg_taxi_zone_lookup.{sql,yml}`,
  `stg_payment_type_ref.{sql,yml}`, `stg_rate_code_ref.{sql,yml}`, `stg_vendor_ref.{sql,yml}`.
- **Names later slices rely on:**
  - `stg_taxi_zone_lookup`: `location_id` BIGINT, `borough`, `zone`, `service_zone`.
  - `stg_payment_type_ref`: `payment_type` BIGINT, `payment_type_desc`.
  - `stg_rate_code_ref`: `rate_code_id` BIGINT, `rate_code_desc`.
  - `stg_vendor_ref`: `vendor_id` INTEGER, `vendor_name`.
- **Constraints copied onto this slice:** 1:1 with bronze, `source()` only, every expression cast
  (the two code lookups widen INTEGER→BIGINT to match the trip codes), `materialized: view`,
  `+schema: silver`, non-empty descriptions.
- **Tests (by file and name):**
  - `stg_taxi_zone_lookup.yml`: `unique` and `not_null` on `location_id`; unit test
    `stg_taxi_zone_lookup_renames_and_casts`.
  - `stg_payment_type_ref.yml`: `unique` and `not_null` on `payment_type`; unit test
    `stg_payment_type_ref_renames_and_casts`.
  - `stg_rate_code_ref.yml`: `unique` and `not_null` on `rate_code_id`; unit test
    `stg_rate_code_ref_renames_and_casts`.
  - `stg_vendor_ref.yml`: `unique` and `not_null` on `vendor_id`; unit test
    `stg_vendor_ref_renames_and_casts`.
- **Check:** one `vdbt build --model <name>` per model, each recorded with its exit code.
- **Acceptance:** all four builds `CHECKED`; counts 265 / 7 / 6 / 4 with the key tests passing.
- **Status:** done — one `vdbt build` over the four models `CHECKED` (PASS=16: 4 unit tests + 8
  `unique` and `not_null` key tests + 4 views); built counts 265 / 7 / 6 / 4 with unique keys (see
  `verification.md`).
- **Commit:** the four models with their YAML and tests.

### S-05 — `int_taxi_trips` (union and conformed joins)

- **Serves:** `R-01` (grain and shared column list), `R-02` (conformed lookups), `R-03` (negatives
  kept).
- **Owning skill:** `generating-dbt-model`.
- **Design:** D-03, D-04, D-05, D-07.
- **Blocked by:** S-02, S-03, S-04.
- **Writes:** `transformation/models/intermediate/int_taxi_trips.sql`,
  `int_taxi_trips.yml`, `transformation/tests/assert_int_taxi_trips_population.sql`.
- **Names later slices rely on:** `service_type` (`yellow`|`green`), `pickup_date` DATE,
  `dropoff_date` DATE, `trip_type` BIGINT, `payment_type_desc`, `rate_code_desc`, `vendor_name`,
  `pickup_borough`, `pickup_zone`, `pickup_service_zone`, `dropoff_borough`, `dropoff_zone`,
  `dropoff_service_zone`, plus every S-02/S-03 measure. Relation `silver.int_taxi_trips`.
- **Constraints copied onto this slice:**
  - `union all` the two staging models with a literal `service_type`, `cast(… as varchar)`; dates as
    `cast(pickup_at as date)` / `cast(dropoff_at as date)`; yellow `trip_type` is
    `cast(null as bigint)`; `airport_fee` is NULL on green and `ehail_fee` is NULL on yellow.
  - Left joins only: the zone lookup twice (pickup and dropoff), the payment, rate and vendor lookups
    once each, on their natural codes. No inner join, no filter, no `coalesce` of a missing
    description to a placeholder (D-04, `R-02`).
  - No surrogate key and no uniqueness contract (D-05); grain is proven by population conservation.
  - `materialized: view`, `+schema: silver`, every output cast, non-empty descriptions.
- **Tests (by file and name):**
  - `int_taxi_trips.yml` unit tests:
    `int_taxi_trips_unions_both_services` (one yellow + one green → two rows with the right
    `service_type`); `int_taxi_trips_unmatched_code_keeps_row_and_nulls_description` (a code absent
    from its lookup keeps the trip and a NULL description); `int_taxi_trips_yellow_trip_type_is_null`
    (yellow NULL, green keeps its code); `int_taxi_trips_null_payment_and_rate_kept` (green NULL
    `payment_type`/`rate_code_id` → NULL descriptions, row survives).
  - `int_taxi_trips.yml` generic `not_null`: `service_type`, `pickup_at`, `dropoff_at`,
    `pickup_date`, `dropoff_date`, `vendor_id`, `pickup_location_id`, `dropoff_location_id`,
    `total_amount`; generic `accepted_values` on `service_type` = `yellow`, `green`.
  - `tests/assert_int_taxi_trips_population.sql`: the intermediate count equals the sum of the two
    staging counts (conservation; it does not reuse the model's own filter).
- **Check:** `vdbt build --model int_taxi_trips` (its tests run with it).
- **Acceptance (`R-01`, `R-02`, `R-03`):** `service_type` counts 34,049 / 681 (34,730);
  `count(*) filter (where vendor_name is null)` and both zone-name null counts are 0; null
  descriptions are `payment_type_desc` 46, `rate_code_desc` 1,942 (1,896 yellow + 46 green);
  `min(total_amount) < 0` and 413 negative rows; one column list carries every S-02/S-03 name.
- **Status:** done — `vdbt build --model int_taxi_trips` `CHECKED`, exit 0 (`PASS=52 WARN=0 ERROR=0`);
  34,730 rows (34,049 yellow / 681 green), 0 null vendor/zone descriptions, payment desc 46, rate
  desc 1,942, 413 negative rows (`min(total_amount)` -208.5), 33,167 non-null `passenger_count`, one
  33-column list (see `verification.md`).
- **Commit:** SQL, YAML, singular test.

### S-06 — `fct_taxi_trips_daily_zone`

- **Serves:** `R-04`, `R-03`, `R-06`.
- **Owning skill:** `generating-dbt-model`.
- **Design:** D-08, D-11, D-12, D-13.
- **Blocked by:** S-05.
- **Writes:** `transformation/models/marts/fct_taxi_trips_daily_zone.sql`,
  `fct_taxi_trips_daily_zone.yml`, `transformation/tests/assert_fct_taxi_trips_daily_zone_grain_unique.sql`.
- **Names later slices rely on:** `pickup_date` DATE, `pickup_location_id` BIGINT, `pickup_zone`,
  `pickup_borough`, `trip_count` BIGINT, `revenue` DOUBLE, `trips_with_passenger_count` BIGINT.
- **Constraints copied onto this slice:**
  - Reads `ref('int_taxi_trips')` only, aggregates by `pickup_date` and `pickup_location_id` with the
    two services pooled; zone attributes come from the already-conformed silver columns (D-11).
  - `revenue` is `sum(total_amount)` including negatives; `trips_with_passenger_count` is
    `count(passenger_count)` (D-12); every aggregate cast to its declared type.
  - `materialized: table`, `+schema: gold`, `access: public`, `contract: { enforced: true }`, a
    `data_type` on every column, `not_null` on grain and count columns, and a singular uniqueness
    test on the two-column grain (D-13).
  - Emit no zero row for a date/zone with no trips.
- **Tests (by file and name):**
  - `fct_taxi_trips_daily_zone.yml` unit test
    `fct_taxi_trips_daily_zone_pools_services_and_keeps_negatives` — three input rows on one
    date/zone (yellow +, green +, yellow −) expect one row with `trip_count` 3, `revenue` the signed
    sum, `trips_with_passenger_count` 2.
  - `fct_taxi_trips_daily_zone.yml` generic `not_null`: `pickup_date`, `pickup_location_id`,
    `trip_count`, `revenue`, `trips_with_passenger_count` (D-13's grain and count columns;
    `pickup_zone` is a description and is checked in acceptance, not enforced — see the planning
    decision above).
  - `tests/assert_fct_taxi_trips_daily_zone_grain_unique.sql`: zero rows with a duplicate
    (`pickup_date`, `pickup_location_id`).
- **Check:** `vdbt build --model fct_taxi_trips_daily_zone`.
- **Acceptance (`R-04`, `R-06`):** 909 rows over 7 dates, revenue 919,500.62, coverage 33,167, no NULL
  zone key, `min(pickup_date)`/`max(pickup_date)` 2024-01-08 / 2024-01-14, grain test passes.
- **Status:** done — `vdbt build --model fct_taxi_trips_daily_zone` `CHECKED`, exit 0
  (`PASS=60 WARN=0 ERROR=0`); 909 rows, 7 dates, revenue 919,500.62, coverage 33,167, trips 34,730,
  0 null zone keys or zone names, dates `2024-01-08`..`2024-01-14` (see `verification.md`).
- **Commit:** SQL, YAML, singular test.

### S-07 — `fct_taxi_trips_monthly_service`

- **Serves:** `R-05`, `R-03`, `R-06`.
- **Owning skill:** `generating-dbt-model`.
- **Design:** D-09, D-10, D-11, D-12, D-13.
- **Blocked by:** S-05.
- **Writes:** `transformation/models/marts/fct_taxi_trips_monthly_service.sql`,
  `fct_taxi_trips_monthly_service.yml`,
  `transformation/tests/assert_fct_taxi_trips_monthly_service_grain_unique.sql`.
- **Names later slices rely on:** `month_start` DATE, `service_type`, `trip_count` BIGINT,
  `revenue` DOUBLE, `trips_with_passenger_count` BIGINT, `is_complete_period` BOOLEAN.
- **Constraints copied onto this slice:**
  - Reads `ref('int_taxi_trips')`; groups by `month_start` and `service_type`; `month_start` is
    `cast(date_trunc('month', pickup_date) as date)` because `date_trunc` returns `TIMESTAMP` on
    DuckDB.
  - `is_complete_period` is computed from the data: the silver window's `min(pickup_date)` is on or
    before `month_start` and its `max(pickup_date)` is on or after `last_day(month_start)` (D-10),
    cast to `BOOLEAN`.
  - Revenue and coverage as S-06 (D-11, D-12); every aggregate cast.
  - `materialized: table`, `+schema: gold`, `access: public`, `contract: { enforced: true }`, a
    `data_type` on every column, `not_null` on grain and count columns, a singular grain test (D-13).
- **Tests (by file and name):**
  - `fct_taxi_trips_monthly_service.yml` unit test
    `fct_taxi_trips_monthly_service_marks_partial_month_incomplete` — a window 2024-01-08..2024-01-14
    expects `is_complete_period = false`.
  - `fct_taxi_trips_monthly_service.yml` unit test
    `fct_taxi_trips_monthly_service_marks_full_month_complete` — a window covering the month's first
    and last day expects `true` (the other side of D-10's branch).
  - `fct_taxi_trips_monthly_service.yml` generic `not_null`: `month_start`, `service_type`,
    `trip_count`, `revenue`, `trips_with_passenger_count`, `is_complete_period`.
  - `tests/assert_fct_taxi_trips_monthly_service_grain_unique.sql`: zero rows with a duplicate
    (`month_start`, `service_type`).
- **Check:** `vdbt build --model fct_taxi_trips_monthly_service`.
- **Acceptance (`R-05`, `R-06`):** 2 rows for 2024-01 with revenue 904,100.37 (yellow) and 15,400.25
  (green), trip counts 34,049 and 681, `is_complete_period` false on both, grain test passes, monthly
  revenue sums to 919,500.62.
- **Status:** done — `vdbt build --model fct_taxi_trips_monthly_service` `CHECKED`, exit 0
  (`PASS=62 WARN=0 ERROR=0`); 2 rows on `2024-01-01`, yellow 34,049 / 904,100.37 / coverage 32,532,
  green 681 / 15,400.25 / coverage 635, `is_complete_period` false on both, monthly sum 919,500.62
  reconciling to S-05 and S-06, 0 null grain (see `verification.md`).
- **Commit:** SQL, YAML, singular test.

### S-08 — contracts (last slice)

- **Serves:** `R-01`..`R-06` (every model this Intent touched).
- **Owning skill:** `generating-dbt-model` (contracts slice).
- **Design:** D-06, D-13; procedure
  `_shared/playbooks/kinds/transformation/references/contracts.md`.
- **Blocked by:** S-02..S-07.
- **Writes:** the properties YAML of the nine models only (explicit `access:`; the marts' enforced
  contract with a `data_type` per column). No SQL change.
- **Constraints copied onto this slice:**
  - `access:` explicit on every model: `protected` on the six staging and the intermediate model,
    `public` on the two marts (boundary layer, D-13).
  - Re-derive each mart `data_type` from the built relation (`describe`); fix the SQL side only by
    returning the work to S-06/S-07.
  - Build the base manifest at the merge-base `d9ff16a` with
    `diff_manifest_contract.py --materialize d9ff16a transformation <out> --deps`, then diff it with
    `target/manifest.json`. `d9ff16a` holds no dbt project, so the base manifest is expected to be
    unproducible: contracts.md then makes the diff invalid (never compatible), so record the missing
    evidence in Verification's `## Gate results` and halt the diff step — do not report it
    `not applicable` and do not promote anything on the strength of the models being new.
  - Run `vdbt build --select` the nine models, then `assert_dbt_destination.py` and
    `assert_readback_tables.py` as their own commands, recording each command and exit code.
- **Tests:** the tests of S-02..S-07 re-run under the contract build; no new test file.
- **Check:** the contract build (`vdbt build --select …`) with the destination and read-back commands
  from contracts.md, or the recorded missing base-manifest evidence where the diff cannot run.
- **Acceptance:** every touched model's `access:` is explicit; each mart column has a `data_type` and
  the build reports no `contract violation`; destination and read-back commands exit 0.
- **Status:** done — six staging models given `access: protected`; manifest shows 2 `public` +
  `enforced` and 7 `protected`. Base manifest at `d9ff16a844c6` unproducible (exit 2, no
  `transformation` dir), recorded as missing evidence, so the contract diff is invalid rather than
  compatible and nothing was promoted on that basis. Contract build `CHECKED`, exit 0,
  `PASS=70 WARN=0 ERROR=0`, 0 `contract violation`; `assert_dbt_destination.py` exit 0
  (`DESTINATION_OK: 9 built relation(s)`), `assert_readback_tables.py` exit 0 (`READBACK_OK`).
  Mart `data_type`s re-derived from `information_schema.columns` and matching the YAML (see
  `verification.md`).
- **Commit:** properties YAML only.

### S-09 — silver conformance amendment (`stg_payment_type_ref`, `int_taxi_trips`)

- **Serves:** `R-01` (one shared column list, one row per trip record), `R-02` (lookups conformed by
  joins that drop no trip and invent none).
- **Reason:** reopened for the approved design amendment — D-17 (payment key renamed
  `payment_type_id`), D-18 (no-natural-key assumption and exact-duplicate guard), D-19 (local
  wall-clock date assumption), D-20 (population test pinned per service); review findings S3, S4, S5
  and S6.
- **Owning skill:** `generating-dbt-model`.
- **Design:** D-17, D-18, D-19, D-20; D-02 and D-05 as amended by them.
- **Blocked by:** S-08 (it edits models already built and contracted).
- **Writes:** `transformation/models/staging/stg_payment_type_ref.sql` and
  `stg_payment_type_ref.yml`; `transformation/models/intermediate/int_taxi_trips.sql` and
  `int_taxi_trips.yml`; `transformation/tests/assert_int_taxi_trips_population.sql` (rewritten); new
  `transformation/tests/assert_int_taxi_trips_no_exact_duplicates.sql`.
- **Names later slices rely on:** `payment_type_id` BIGINT — the trip code on `int_taxi_trips` and the
  key on `stg_payment_type_ref` — replacing `payment_type` on both; `payment_type_desc` unchanged;
  `pickup_date` / `dropoff_date` documented as local wall-clock dates.
- **Constraints copied onto this slice:**
  - D-17: the rename lands at the union only. `stg_yellow_tripdata` and `stg_green_tripdata` keep the
    source's own `payment_type`; `stg_payment_type_ref` publishes its key as `payment_type_id`; the
    join reads `on t.payment_type_id = p.payment_type_id`, because the `trips` CTE has already renamed
    the column the join matches on. Both models are `protected`, so this is not a breaking published
    change.
  - D-18: the model description states that the source publishes no natural trip key and that a record
    is assumed unique per row; the duplicate guard enforces the assumption. No surrogate key is added.
  - D-19: the `pickup_date` and `dropoff_date` descriptions state they are the local wall-clock
    calendar date of the naive `TIMESTAMP` the source records — New York local time, no stored offset,
    no conversion applied.
  - Both models stay `materialized: view`, `+schema: silver`, `access: protected`, every output
    expression cast to its declared type.
- **Tests (by file and name):**
  - `stg_payment_type_ref.yml`: `unique` and `not_null` move to `payment_type_id`; unit test
    `stg_payment_type_ref_renames_and_casts` updated to the new key name.
  - `int_taxi_trips.yml`: the four unit tests (`int_taxi_trips_unions_both_services`,
    `int_taxi_trips_unmatched_code_keeps_row_and_nulls_description`,
    `int_taxi_trips_yellow_trip_type_is_null`, `int_taxi_trips_null_payment_and_rate_kept`) updated to
    `payment_type_id` in both the given rows and the expected rows.
  - `tests/assert_int_taxi_trips_population.sql`: pins each service separately — `count(*)` and
    `sum(total_amount)` for yellow against `stg_yellow_tripdata` and for green against
    `stg_green_tripdata` — so a swapped service, or a dropped row paired with a duplicated one, fails.
    Revenue compared at two decimal places (D-21).
  - `tests/assert_int_taxi_trips_no_exact_duplicates.sql` (new): groups over the whole column list and
    returns any row repeated more than once (D-18).
- **Check:** `vdbt build --select stg_payment_type_ref int_taxi_trips` (their tests run with them).
- **Acceptance (`R-01`, `R-02`):** build `CHECKED` and every test passes; 34,730 rows (34,049 yellow /
  681 green); each service's count and two-decimal revenue equal its staging model; the duplicate
  guard returns 0 rows; `payment_type_id` present and `payment_type` absent from both relations;
  payment-description nulls still 46, rate-description nulls 1,942, negative rows 413.
- **Status:** done at `a1b9cfb` — `payment_type` renamed to `payment_type_id` at the union and on the
  payment lookup (the trip staging models keep the source's `payment_type`); descriptions state the
  no-natural-key assumption and the local wall-clock dates; the population test is pinned per
  service; the exact-duplicate guard is added. Check `vdbt build --select "stg_payment_type_ref
  int_taxi_trips"` exit 0, `PASS=21 WARN=0 ERROR=0`, `CHECKED … {'pass': 19, 'success': 2}`,
  invocation `413583f7-796c-48f0-895f-6461a4d06eec`. Acceptance recomputed in the sandbox: 34,730
  rows (34,049 yellow / 681 green), each service matching its own staging model's count and 2-dp
  revenue, 0 duplicate groups, `payment_type_id` BIGINT present and `payment_type` absent on both
  relations, 46 null payment descriptions, 1,942 null rate descriptions, 413 negative rows.
  `vdrun current --at a1b9cfb --record …` → `CURRENT`, exit 0. Evidence in `verification.md`. The
  join clause above was corrected from `t.payment_type` to `t.payment_type_id`: D-17 renames at the
  union, so the join matches the renamed column, and the original sentence contradicted its own
  preceding clause.
- **Commit:** the two models, their YAML and both singular tests.

### S-10 — `fct_taxi_trips_monthly_service`: per-service completeness window

- **Serves:** `R-05`, `R-06`.
- **Reason:** reopened for the approved design amendment — D-15 (each service's completeness window
  computed from that service's own trips, superseding D-10's pooled window); review finding accepted
  by the user.
- **Owning skill:** `generating-dbt-model`.
- **Design:** D-15, D-09, D-11, D-12, D-13, D-21.
- **Blocked by:** S-09.
- **Writes:** `transformation/models/marts/fct_taxi_trips_monthly_service.sql` and
  `fct_taxi_trips_monthly_service.yml`.
- **Names later slices rely on:** the same column list — `month_start` DATE, `service_type` VARCHAR,
  `trip_count` BIGINT, `revenue` DOUBLE, `trips_with_passenger_count` BIGINT, `is_complete_period`
  BOOLEAN.
- **Constraints copied onto this slice:**
  - The window bounds are grouped by `service_type` and joined to the month-service rows on
    `service_type`, so a service whose horizon starts late or ends early is marked incomplete
    independently of the other.
  - `month_start` stays `cast(date_trunc('month', pickup_date) as date)`; `is_complete_period` stays
    `cast(<predicate> as boolean)`.
  - Revenue keeps its published type: `cast(sum(total_amount) as double)` (D-21). Its description says
    the column is a binary floating-point sum of `total_amount`, so it can carry a tail beyond the
    cent and should be compared at two decimal places rather than for exact money equality.
  - `materialized: table`, `+schema: gold`, `access: public`, `contract: { enforced: true }`, a
    `data_type` on every column, `not_null` on the grain and count columns (D-13).
- **Tests (by file and name):**
  - `fct_taxi_trips_monthly_service.yml`: the two existing unit tests still hold —
    `fct_taxi_trips_monthly_service_marks_partial_month_incomplete` and
    `fct_taxi_trips_monthly_service_marks_full_month_complete`.
  - `fct_taxi_trips_monthly_service.yml` unit test
    `fct_taxi_trips_monthly_service_marks_each_service_independently` (new): in one month, one
    service's rows span the whole month and the other's cover only part of it — the first row is
    `is_complete_period = true` and the second `false`, the branch D-15 exists for.
  - `fct_taxi_trips_monthly_service.yml` generic `not_null`: `month_start`, `service_type`,
    `trip_count`, `revenue`, `trips_with_passenger_count`, `is_complete_period`.
  - `tests/assert_fct_taxi_trips_monthly_service_grain_unique.sql`: unchanged; zero duplicate
    (`month_start`, `service_type`) rows.
- **Check:** `vdbt build --model fct_taxi_trips_monthly_service`.
- **Acceptance (`R-05`, `R-06`):** 2 rows for 2024-01, yellow 34,049 trips / 904,100.37 revenue /
  coverage 32,532 and green 681 / 15,400.25 / 635, both `is_complete_period` false, grain test passes,
  monthly revenue sums to 919,500.62 at two decimal places and reconciles to S-05 and S-06.
- **Commit:** SQL and YAML together.

### S-11 — `fct_taxi_trips_daily_zone`: warn-level zone tests and the revenue wording

- **Serves:** `R-04`, `R-03`.
- **Reason:** reopened for the approved design amendment — D-16 (`pickup_zone` and `pickup_borough`
  checked at `severity: warn`) and D-21 (revenue documented as a float sum).
- **Owning skill:** `generating-dbt-model`.
- **Design:** D-16, D-21, D-08, D-11, D-12, D-13.
- **Blocked by:** S-09.
- **Writes:** `transformation/models/marts/fct_taxi_trips_daily_zone.yml` only; no SQL change.
- **Constraints copied onto this slice:**
  - `pickup_zone` and `pickup_borough` carry `not_null` at `severity: warn`, so a future unmapped
    location id surfaces as a warning instead of blocking the build; the grain and count columns keep
    `error` severity (D-16, D-13).
  - The `revenue` description says the column is a binary floating-point sum of `total_amount` and
    should be compared at two decimal places; the `data_type` stays `double` (D-21).
  - Nothing else in the model changes: same grain, same columns, same contract.
- **Tests (by file and name):** `fct_taxi_trips_daily_zone.yml` gains the warn-level `not_null` on
  `pickup_zone` and `pickup_borough`; the unit test
  `fct_taxi_trips_daily_zone_pools_services_and_keeps_negatives`, the error-level `not_null` list and
  `tests/assert_fct_taxi_trips_daily_zone_grain_unique.sql` are unchanged.
- **Check:** `vdbt build --model fct_taxi_trips_daily_zone`.
- **Acceptance (`R-04`):** build `CHECKED`, the two new warn-level tests PASS with 0 nulls in this
  window, 909 rows over 7 dates, revenue 919,500.62 at two decimal places, coverage 33,167, no null
  zone key, grain test passes.
- **Commit:** the properties YAML.

### S-12 — contracts, re-promoted after the amendment

- **Serves:** `R-01`..`R-06` (every model this Intent touched).
- **Reason:** reopened for the approved design amendment — the models changed under S-09..S-11, so the
  contract promotion S-08 made no longer describes the built relations.
- **Owning skill:** `generating-dbt-model` (contracts slice).
- **Design:** D-13, D-21; procedure
  `_shared/playbooks/kinds/transformation/references/contracts.md`.
- **Blocked by:** S-09, S-10, S-11.
- **Writes:** the properties YAML of the nine models only, where a contract, `data_type` or `access:`
  must be re-derived from the built relation. No SQL change.
- **Constraints copied onto this slice:**
  - `access:` explicit on every model: `protected` on the six staging and the intermediate model,
    `public` on the two marts.
  - Re-derive each mart `data_type` from the built relation (`describe`); the rename under S-09 must
    leave no `payment_type` reference behind.
  - The base manifest at `d9ff16a` still cannot be materialised (no `transformation` directory there),
    so the contract diff stays invalid rather than compatible: record the missing evidence in
    Verification's `## Gate results` and promote nothing on the strength of the models being new.
  - Run `vdbt build --select` the nine models, then `assert_dbt_destination.py` and
    `assert_readback_tables.py` as their own commands, recording each command and exit code.
- **Tests:** the tests of S-02..S-11 re-run under the contract build; no new test file.
- **Check:** the contract build with the destination and read-back commands from `contracts.md`, or the
  recorded missing base-manifest evidence where the diff cannot run.
- **Acceptance:** every touched model's `access:` is explicit; each mart column has a `data_type`; the
  build reports no `contract violation`; the destination and read-back commands exit 0.
- **Commit:** properties YAML only.

## Requirement coverage

| Requirement | Slices |
| --- | --- |
| `R-01` | S-01, S-02, S-03, S-04, S-05, S-08, S-09, S-12 |
| `R-02` | S-03, S-04, S-05, S-08, S-09, S-12 |
| `R-03` | S-05, S-06, S-07, S-10, S-11, S-12 |
| `R-04` | S-06, S-11, S-12 |
| `R-05` | S-07, S-10, S-12 |
| `R-06` | S-06, S-07, S-09, S-10, S-12 |

Every slice's inputs come from an earlier slice or already exist; no slice runs the whole verification
or opens a pull request.

## Raised items

- `R-01` and `R-02` name the silver relation `silver.taxi_trips` in their acceptance text, while the
  approved design (D-07, and the design frontmatter's artifact list) names the intermediate model
  `int_taxi_trips`, which the recorded schema puts in `silver`. Planning follows the design:
  `silver.int_taxi_trips`. The Requirement text is left exactly as written; aligning it is a
  `capturing-requirements` change only if the user asks for it.
- The repository has no `AGENTS.md`, so it needs onboarding, which seeds the Domain's conventions.
  S-01 continues without it.
- The contracts manifest diff has no base project to materialise at `d9ff16a`; S-08 records that as
  missing evidence rather than a pass.

## Frontier

`S-01`..`S-08` are built, each with its gate row and execution evidence filed, and `S-09` is built at
`a1b9cfb` (`CURRENT`). The approved design amendment (D-15..D-21) now reopens the two marts beneath
the amended silver relation, so the frontier is `S-10` and `S-11`, which are unblocked and touch
different models; `S-12` closes the amendment by re-promoting the contracts once both have built.
Verification at the resulting commit is `verifying`'s next step.