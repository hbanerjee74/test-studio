---
intent: 8a593909-b5d2-425e-9154-14178747d60a
artifacts: [tests/assert_trip_count_matches_bronze, tests/assert_daily_zone_revenue_conserves_trips, tests/assert_monthly_service_summary_conserves_trips, tests/assert_monthly_service_summary_marks_edge_period]
---

# transformation tests

## Decisions

- `D-01` Grain uniqueness is proven with dbt's built-in `unique` generic test where the grain is one column (`stg_*` keys, `trips.trip_id`) and with a singular SQL test where it is composite (`daily_zone_revenue`, `monthly_service_summary`). A composite grain has no built-in test without a package, and D-07 of the project record declines a package. Source: R-03, R-05, R-06, R-07, R-08.
- `D-02` Every key and foreign key carries `not_null` and `relationships`; every measure a mart must always populate carries `not_null`. A `NULL` key silently equals another `NULL` key in a join, so the tests name the key columns rather than relying on the join. The exception is `daily_zone_revenue.pickup_location_id`: its design (`gold-daily-zone-revenue` D-05) keeps a trip whose pickup zone has no lookup row, so that column carries `not_null` and the warn-severity singular test `assert_daily_zone_revenue_unmatched_zone_trips` instead of a blocking `relationships` test (the daily mart's D-09). Source: R-08; `authoring-and-tests.md` § Unit and data tests.
- `D-03` Conservation is a singular test rather than a generic one, because it compares one relation's aggregate with another's: `silver.trips` count against yellow + green bronze counts, each mart's `trip_count` and `revenue_amount` against `silver.trips`. The test is a population check over the whole relation and reuses no filter from the model, so a model that drops rows cannot pass by also dropping them from its own predicate. Source: R-03, R-06, R-07.
- `D-04` The monthly edge-period mark is tested positively: every `2024-01-01` row must carry `is_incomplete_period = true`, and no other month may. The test reads the month boundary from the row's own `month_start`, not from a hardcoded list of the other months, so it keeps holding when a wider extract arrives. Source: R-07; requirement § Business decisions.
- `D-05` Unit tests cover the branches a data test cannot see on a one-week extract: the `trips` union carrying one row per service, the unknown-zone coalesce, the zero-tip rule, and both sides of the edge-period flag. Fixtures are inline `given`/`expect` rows, so they prove the SQL and not the current data. Source: R-08; `authoring-and-tests.md` § Unit and data tests.
- `D-06` The tests live under `transformation/tests/` (singular) and inside each model's properties YAML (generic and unit), so `vdbt build` runs them with the models they cover and no separate invocation is needed. Source: R-08; `transformation.md` § Plan.

## Rejected

- A row-count assertion against a hardcoded number — the extract is refreshed, so a fixed count would fail on the next load without anything being wrong.
- Testing the edge-period flag by listing January's rows by name — the rule follows the data window and must keep holding for another window.

## Consumers

- `vdbt build` and any later verification run, which read these tests as the proof the models keep their declared promises.

## History

- 2026-12-14 — 8a593909 — initial design of the singular, generic and unit tests — D-01..D-06 — terms: none new (the Domain keeps no CONTEXT.md) — approved: "Do requirements, design and build without asking questions: make reasonable assumptions and document them in the repository."
- 2026-12-14 — 8a593909 — critic remediation `ref-vd8990-29c0d92e`: D-02 gained the `daily_zone_revenue.pickup_location_id` exception, so the blocking `relationships` gate no longer contradicts the daily mart's D-05.
