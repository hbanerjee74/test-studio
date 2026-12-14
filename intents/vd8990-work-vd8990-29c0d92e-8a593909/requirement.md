---
intent: 8a593909-b5d2-425e-9154-14178747d60a
kinds: [transformation]
stop-design: approved
stop-design-words: "Do requirements, design and build without asking questions: make reasonable assumptions and document them in the repository."
stop-ship: approved
stop-ship-words: "Approve shipping"
---

# Requirement: silver and gold taxi models over the bronze tables

## Ask

Build a runnable dbt project on the Domain's DuckDB platform that reads the tables
already landed in `bronze` — `bronze.yellow_tripdata`, `bronze.green_tripdata`, the
`bronze.*_ref` lookups and `bronze.taxi_zone_lookup` — and produces:

- a **silver** layer that conforms yellow and green trips to one trip grain with shared
  column names, and conforms the zone, payment, rate-code and vendor lookups;
- a **gold** layer holding at least two aggregate marts (daily zone revenue and a
  monthly service-type summary).

The user asked for requirements, design and build without questions: assumptions are
made, documented in the repository, and listed under Business decisions below.

Consumers are analysts and downstream marts reading the Domain's DuckDB database;
nothing outside this repository consumes these relations yet.

## Requirements

- `R-01` A dbt project lives at `transformation/`, the path this platform's runtime expects, and parses against the Domain's DuckDB sandbox. — accepted when `vdbt parse` exits 0 and its evidence names the sandbox target — source: request ("keep the dbt project where this platform expects it"), derived (`DBT_PROJECT_MISSING: no dbt_project.yml in /workspace/transformation`)
- `R-02` The six bronze relations are declared as dbt sources in `transformation/models/sources.yml`, in schema `bronze`, with no catalog key. — accepted when `vdbt ls --resource-type source` names exactly the six source tables — source: request, derived (`templates/sources.yml`, `dialect.md` § dbt targets)
- `R-03` Silver holds one current row per trip across both services, keyed by a deterministic `trip_id`, and the trip count equals the bronze trip count (yellow + green). — accepted when `select count(*), count(distinct trip_id) from silver.trips` returns one row with equal counts and that count equals `select count(*) from bronze.yellow_tripdata` + `select count(*) from bronze.green_tripdata` — source: request ("one trip grain")
- `R-04` Silver `trips` carries the shared column set for both services: `service_type`, `vendor_id`, `pickup_at`, `dropoff_at`, `trip_date`, `pickup_location_id`, `dropoff_location_id`, `rate_code_id`, `payment_type_id`, `passenger_count`, `trip_distance`, `trip_duration_minutes`, the fare components, the surcharges, `total_amount`, `store_and_fwd_flag`, `trip_type` — every model's YAML declares each column with a `data_type` and the built relation matches it. — accepted when the model's enforced contract test passes and `select * from silver.trips limit 0` describes exactly those columns — source: request ("shared column names"), derived (bronze column inventory)
- `R-05` Silver conforms the four lookups: `zone` keyed by `location_id` (265 rows), `payment_type` keyed by `payment_type_id` (7), `rate_code` keyed by `rate_code_id` (6), `vendor` keyed by `vendor_id` (4) — each unique on its key with no null key. — accepted when each relation's `count(*)`/`count(distinct key)` equals those counts and the uniqueness tests pass — source: request, derived (bronze lookup profiles)
- `R-06` Gold `daily_zone_revenue` holds one row per (`pickup_date`, `service_type`, `pickup_location_id`) and conserves the silver population: its `trip_count` sums to the silver trip count and its `revenue_amount` sums to `sum(total_amount)` on silver. — accepted when the grain-uniqueness test passes and the conservation query returns zero difference — source: request ("daily zone revenue"), derived (grain choice D-02)
- `R-07` Gold `monthly_service_summary` holds one row per (`month_start`, `service_type`), conserves the silver population, and marks a month whose boundary the data window cuts short. — accepted when the grain-uniqueness test passes, the conservation query returns zero difference, and the 2024-01 rows carry `is_incomplete_period = true` — source: request ("monthly service-type summary"), default (edge-period rule)
- `R-08` Every model is documented (description plus a column description) and tested (not-null on keys and measures that must exist, uniqueness on every grain, relationships to the conformed lookups), and a full `vdbt build` runs green in the sandbox. — accepted when `vdbt build` exits 0 with all tests passing and `describe_asset` reports no undescribed column — source: request ("runnable"), default (Domain test convention absent)
- `R-09` The work is committed on the Intent branch and the branch is pushed to origin. — accepted when `git log origin/<branch>..HEAD` is empty and `git status --porcelain` is clean — source: request

## Business decisions

| Decision | Value | Source |
| --- | --- | --- |
| Grain of `silver.trips` | one row per trip, `trip_id` = md5 of service, vendor, pickup/dropoff timestamps, pickup/dropoff location and `total_amount` | request, derived |
| Grain of `gold.daily_zone_revenue` | one row per `pickup_date` × `service_type` × `pickup_location_id` | derived (finer than date × zone; keeps service without a second mart) |
| Grain of `gold.monthly_service_summary` | one row per `month_start` × `service_type` | request |
| Revenue measure | `sum(total_amount)` as recorded, negative values included (refunds/adjustments net out); no row is filtered out | default (keep every row) |
| Trip count measure | every silver row counts as one trip, including rows with zero or negative `total_amount` and non-positive duration | default (keep every row) |
| NULL `passenger_count` | stays NULL in silver; each mart publishes `trips_with_passenger_count` beside `total_passengers` | default (Coverage rule) |
| Zero tips | a zero `tip_amount` is not a tip: `tipped_trip_count` counts rows with `tip_amount > 0` | default (Coverage rule) |
| Unmatched lookup keys | every row kept: left joins, missing description becomes `'Unknown'`; rate code 99 and NULL rate codes therefore appear as unknown | default (keep every row) |
| Edge period, monthly mart | January 2024 is cut short by the 2024-01-08..2024-01-14 data window: kept and marked `is_incomplete_period = true` | default (edge-period rule) |
| Daily mart edge periods | all seven days 2024-01-08..2024-01-14 are whole calendar days in the window, so no daily row is marked incomplete | derived |
| Materialization | staging and lookups `view`, `silver.trips` and both gold marts `table` | derived (design record D-04) |
| Schema of each folder | `silver` and `gold`, logical names declared in `dbt_project.yml` | derived (design record `## Schema`) |

## Out of scope

- No change to `bronze`: the landed tables, their columns and their load metadata are read only.
- No ingestion pipeline, no orchestration schedule, no semantic-layer (`logical-model/`) or
  ontology document, no ODCS data contract: the repository declares none of these paths.
- The Studio placeholder `README.md` and `sample_data.csv` stay untouched; project
  documentation is added beside them.

## Open questions

None. Every branch the transformation playbook names is settled by the request or by a
named default, and the user asked for no questions; the open items are assumptions
recorded above, revisable on request.