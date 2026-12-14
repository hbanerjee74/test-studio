---
intent: 8a593909-b5d2-425e-9154-14178747d60a
artifacts: [daily_zone_revenue]
---

# gold daily zone revenue

## Decisions

- `D-01` Grain: one row per `pickup_date` × `service_type` × `pickup_location_id`. The request's "daily zone revenue" fixes date and zone; service type is kept in the key so a day's yellow and green revenue stay separable, and the monthly mart can roll this up without re-reading the trips. Source: R-06; requirement § Business decisions.
- `D-02` Zone dimension: the **pickup** zone. A trip's revenue is attributed where the trip starts; dropoff-zone revenue would double-count the same dollars across two zones and is a separate mart if asked for later. Source: R-06.
- `D-03` `revenue_amount` is `sum(total_amount)` as recorded, negative values included, so a day's figure is net of refunds and adjustments. `fare_amount`, `tip_amount` and `tolls_amount` are summed beside it as components, not subtotals of each other. Source: R-06; requirement § Business decisions.
- `D-04` Coverage counts: `total_passengers` sums `passenger_count` and `trips_with_passenger_count` counts the rows carrying a non-null passenger count, so a NULL passenger count is visible rather than read as zero. `tipped_trip_count` counts rows with `tip_amount > 0`, because a recorded zero is not a tip. Source: R-06; `_shared/playbooks/kinds/transformation.md` § Intent, Coverage.
- `D-05` A trip whose pickup location has no lookup row is kept: the zone columns are left-joined and `pickup_borough`, `pickup_zone` and `pickup_service_zone` coalesce to `'Unknown'`; `pickup_location_id` keeps the source id. Source: R-06; transformation § Intent, Unmatched and null keys.
- `D-06` Only groups holding at least one trip are emitted; a date × zone pair with no trips does not appear as a zero row. Source: R-06; requirement § Business decisions.
- `D-07` Materialised as a `public` table with `contract: {enforced: true}` and a `data_type` on every column; money and distance measures are `DOUBLE`, matching silver, so no rounding step separates this mart from its source. Source: R-06, R-08.
- `D-08` `pickup_date` spans the silver `trip_date`; every date in the extract is a whole calendar day, so no daily row is marked incomplete. Source: R-06; requirement § Business decisions.
- `D-09` Referential integrity from `pickup_location_id` to the zone lookup is a monitored signal, not a gate. D-05 keeps a trip whose pickup zone has no lookup row, so a blocking `relationships` test would fail on a wider extract for a row the design requires. The check is the singular test `assert_daily_zone_revenue_unmatched_zone_trips` at `warn` severity, which reports each unmatched id with its trip count and date span. Source: R-06, R-08; critic review `ref-vd8990-29c0d92e`.

## Grain

One row per `pickup_date` × `service_type` × `pickup_location_id` (D-01).

Emitting one row per date × zone, the alternative, merges yellow and green revenue and would
force a second mart for the service split the monthly summary needs.

## Artifacts

- `transformation/models/gold/daily_zone_revenue.sql` — `model`, `table`, relation `gold.daily_zone_revenue`; depends on `silver.trips` and `silver.stg_taxi_zone_lookup`; output: the contract of D-07.
- `transformation/models/gold/daily_zone_revenue.yml` — its properties: descriptions, declared `data_type`s, `not_null` and grain `unique` tests, and a `not_null` on `pickup_location_id` whose referential check is the warn-severity test of D-09 rather than a blocking `relationships` test.

## Rejected

- Grain of one row per date × zone with services merged — it would lose the service split the monthly mart needs.
- Attributing revenue to both pickup and dropoff zones — the same dollars would appear twice in any total over the mart.
- Emitting zero rows for every zone × day — the extract would then assert that no trip happened in zones the source never covers.

## Consumers

- Analysts reading daily zone performance; the monthly service summary reads the same silver grain but not this mart.

## History

- 2026-12-14 — 8a593909 — initial design of the daily zone revenue mart — D-01..D-08 — terms: none new (the Domain keeps no CONTEXT.md) — approved: "Do requirements, design and build without asking questions: make reasonable assumptions and document them in the repository."
- 2026-12-14 — 8a593909 — critic remediation `ref-vd8990-29c0d92e`: the blocking `relationships` test contradicted D-05, so it became the warn-severity check of D-09 — no model output, grain or contract changed.
