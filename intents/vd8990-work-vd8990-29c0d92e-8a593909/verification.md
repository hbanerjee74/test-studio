---
intent: 8a593909-b5d2-425e-9154-14178747d60a
---

# Verification: silver and gold taxi models, remediation of critic review `ref-vd8990-29c0d92e`

`verdict: unrun` at `2176e7243f4998e467fde55acd6aa52ea558129e`: work in progress.

Integration target: `main` (`git ls-remote --symref origin HEAD` → `refs/heads/main`; no open pull
request names a base). Merge-base `d9ff16a844c6ec0dd134927cc024c592ceac916f`, branch 6 ahead,
0 behind.

## Coverage

| Item | Evidence | Expected from | Result | At |
| --- | --- | --- | --- | --- |
| `R-01` project lives at `transformation/`, parses against the DuckDB sandbox | `vdbt parse`; `vdbt ls --resource-type source` | dbt's own parse exit and the six bronze tables named in `models/sources.yml` | unrun | |
| `R-02` six bronze relations declared as sources in schema `bronze`, no catalog key | `vdbt ls --resource-type source`; read of `models/sources.yml` | bronze source inventory: `yellow_tripdata`, `green_tripdata`, `taxi_zone_lookup`, `payment_type_ref`, `rate_code_ref`, `vendor_ref` | unrun | |
| `R-03` one silver row per trip, deterministic `trip_id`, count equals bronze yellow+green | independent count query over the sandbox vs bronze source counts | `bronze.yellow_tripdata` + `bronze.green_tripdata` row counts read from the read-only domain database | unrun | |
| `R-04` silver `trips` carries the shared column set, every column typed and matching the built relation | enforced contract test; column inventory of `silver.trips` | the column list R-04 declares, compared with the built relation | unrun | |
| `R-05` four lookups conformed, unique keys, no null key | per-relation `count(*)`/`count(distinct key)` and uniqueness tests | independent counts read from the bronze lookup sources | unrun | |
| `R-06` `daily_zone_revenue` grain unique and conserves silver population | grain test; conservation query recomputing `sum(total_amount)` from silver | `silver.trips` recomputation, independent of the mart's SQL | unrun | |
| `R-07` `monthly_service_summary` grain unique, conserves silver, marks the cut-short month | grain test; conservation query; edge-period test and inspection of the 2024-01 rows | the bronze pickup window (2024-01-08..2024-01-14), not the mart's own flag | unrun | |
| `R-08` every model documented and tested; full build green | `vdbt build --verify`; `describe_asset` per asset | dbt test results and the asset catalog's own description coverage | unrun | |
| `R-09` committed on the Intent branch and pushed to origin | `git status --porcelain`; `git log origin/<branch>..HEAD` | git itself | unrun | |
| `A-01` `silver.stg_yellow_tripdata` | read model SQL + built relation | design `silver-trips.md` D-02..D-05 and `bronze.yellow_tripdata` columns | unrun | |
| `A-02` `silver.stg_green_tripdata` | read model SQL + built relation | design `silver-trips.md` D-02..D-05, incl. `ehail_fee`/`trip_type`, `airport_fee` NULL | unrun | |
| `A-03` `silver.stg_taxi_zone_lookup` | read model SQL + built relation | `bronze.taxi_zone_lookup` | unrun | |
| `A-04` `silver.stg_payment_type_ref` | read model SQL + built relation | `bronze.payment_type_ref` | unrun | |
| `A-05` `silver.stg_rate_code_ref` | read model SQL + built relation | `bronze.rate_code_ref` | unrun | |
| `A-06` `silver.stg_vendor_ref` | read model SQL + built relation | `bronze.vendor_ref` | unrun | |
| `A-07` `silver.trips` | read model SQL; contract; key tests | design `silver-trips.md` D-01, D-06, D-07 | unrun | |
| `A-08` `gold.daily_zone_revenue` | read model SQL; contract; grain, conservation, unmatched-zone tests | design `gold-daily-zone-revenue.md` D-01..D-08 | unrun | |
| `A-09` `gold.monthly_service_summary` | read model SQL; contract; grain, conservation, edge tests | design `gold-monthly-service-summary.md` D-01..D-07 | unrun | |
| `A-10` `dbt_project.yml`, `macros/generate_schema_name.sql`, `models/sources.yml`, `.gitignore` | read files; built relation schemas | DuckDB family template and the design's schema decisions | unrun | |
| `A-11` tests: six singular tests, model-level generic and unit tests, the new unmatched-zone test | `vdbt build --verify`; each test's SQL read | design `transformation-tests.md`; the remediation decision in `gold-daily-zone-revenue.md` D-05 | unrun | |
| Gate: data and unit tests at this commit | `vdbt build --verify` (async, 3600s) + `vdrun dbt check` evidence | dbt's own exit code | unrun | |
| Gate: impacted set / lineage | `get_lineage` closure `+<asset>+` | asset catalog graph | unrun | |
| Gate: contracts (access explicit, public enforced, every column typed) | read each model YAML; `diff_manifest_contract.py` if a base manifest is producible | merge-base `d9ff16a` has no dbt project | unrun | |
| Gate: weakening comparison against merge-base | `diff_data_tests.py`, `diff_manifest_contract.py`, both SQL versions read | merge-base `d9ff16a` | unrun | |
| Gate: dev-artifact scan | grep for `dev_mode`, `.add_limit()`, hardcoded env id, edited profile target | repository contents | unrun | |
| Gate: baseline cross-check | `vdrun dbt baseline` | its own `published` value | unrun | |
| Gate: orchestration coverage | `vdrun orch report coverage --authored` | its own report | unrun | |
| Gate: project audit (`dbt_project_evaluator`) | `vdbt build --select package:dbt_project_evaluator` or `vdrun brief dbt-model` reason | installed packages | unrun | |
| Gate: words — descriptions, design decisions, README agree with the built relations | read docs vs built relations; recompute each number | source data and code | unrun | |
| Gate: scope — nothing outside the slices' files changed | `git diff --name-only d9ff16a..HEAD` | slice `Writes:` lists | unrun | |
| Gate: Domain's own check-only test and lint commands | `AGENTS.md`, else the repo map's `commands` | repository | unrun | |

## Gate results

| Gate | Command | Exit | Outcome | At |
| --- | --- | --- | --- | --- |

## Discovery

## Execution evidence