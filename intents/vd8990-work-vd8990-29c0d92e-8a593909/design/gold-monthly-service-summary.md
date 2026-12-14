---
intent: 8a593909-b5d2-425e-9154-14178747d60a
artifacts: [monthly_service_summary]
---

# gold monthly service summary

## Decisions

- `D-01` Grain: one row per `month_start` × `service_type`. `month_start` is the first calendar day of the pickup month, cast to `DATE`; yellow and green are separate rows, which is the request's "service-type summary". Source: R-07.
- `D-02` The mart reads `silver.trips` directly rather than rolling up `daily_zone_revenue`: the daily mart aggregates over zones and would need a second aggregation whose intermediate columns are not all additive (averages). The two marts therefore share a grain below them, not a dependency. Source: R-07; `layer-roles.md` § Gold.
- `D-03` Edge period: January 2024 is the first and last month of the extract and the extract covers only part of it, so every row of that month carries `is_incomplete_period = true`; a month fully inside the data window carries `false`. The rule compares the month to the first and last pickup instant in silver, so it follows the data on every rebuild. Source: R-07; `transformation.md` § Intent, Edge periods — default "keep it and mark it incomplete".
- `D-04` `active_days` counts distinct `trip_date` values in the month, so a reader can see how much of a marked month the data actually covers. Source: R-07.
- `D-05` Measures: `revenue_amount` is `sum(total_amount)` including negative values; `fare_amount`, `tip_amount` and `tolls_amount` are components; `avg_revenue_per_trip`, `avg_trip_distance_miles` and `avg_trip_duration_minutes` divide by `trip_count`, the row population, not a filtered one. `total_passengers`, `trips_with_passenger_count` and `tipped_trip_count` carry the same coverage reading as the daily mart. Source: R-07; requirement § Business decisions.
- `D-06` Materialised as a `public` table with `contract: {enforced: true}` and a `data_type` on every column. Source: R-07, R-08.
- `D-07` Only months holding at least one trip are emitted. Source: R-07; requirement § Business decisions.

## Grain

One row per `month_start` × `service_type` (D-01).

Rolling the daily mart up instead, the alternative, is rejected in D-02 because its averages
are not additive.

## Artifacts

- `transformation/models/gold/monthly_service_summary.sql` — `model`, `table`, relation `gold.monthly_service_summary`; depends on `silver.trips`; output: the contract of D-06.
- `transformation/models/gold/monthly_service_summary.yml` — its properties: descriptions, declared `data_type`s, `not_null` and grain `unique` tests.

## Rejected

- Dropping the cut-short month — it would silently remove the only month in the extract.
- Keeping it unmarked — a reader would compare a one-week month with a whole month and read the gap as a real decline.
- Deriving the monthly mart from the daily mart — averages do not roll up, and the daily mart's zone dimension is not needed here.

## Consumers

- Analysts comparing yellow and green performance by month; a future quarter or year rollup would read this mart.

## History

- 2026-12-14 — 8a593909 — initial design of the monthly service summary mart — D-01..D-07 — terms: none new (the Domain keeps no CONTEXT.md) — approved: "Do requirements, design and build without asking questions: make reasonable assumptions and document them in the repository."
