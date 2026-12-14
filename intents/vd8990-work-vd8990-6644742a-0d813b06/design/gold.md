---
intent: 0d813b06-7492-4929-843f-87a2503f948f
artifacts: [fct_taxi_trips_daily_zone, fct_taxi_trips_monthly_service]
---

# Gold revenue marts

## Decisions

- `D-08` `fct_taxi_trips_daily_zone` holds one row per pickup date and pickup zone, with yellow and
  green pooled into the same row, publishing the zone's id, zone name and borough, the trip count, the
  revenue and the count of trips carrying a passenger count. Source: R-04.
- `D-09` `fct_taxi_trips_monthly_service` holds one row per month and service type, publishing the
  month start, the service type, the trip count, the revenue, the count of trips carrying a passenger
  count and a completeness marker. Source: R-05.
- `D-10` A month is marked incomplete unless the silver window covers it whole — the window's first
  pickup date on or before the month's first day and its last pickup date on or after the month's last
  day — so the marker is computed from the data rather than pinned to one period. Source: user answer
  "keep it marked incomplete", R-05.
- `D-11` Both marts take revenue as the sum of the trip's total amount, including negative amounts, and
  take the zone attributes from the lookup columns already conformed onto the silver relation rather
  than joining bronze again. Source: R-03, R-06.
- `D-12` `trips_with_passenger_count` counts the rows whose passenger count is present. Reason: an
  aggregate over a measure some rows lack publishes that count beside it, so a reader can tell how much
  of the population the measure covers. Source: R-04, R-05, Coverage default.
- `D-13` Both marts materialise as `table` with an enforced contract, an explicit data type on every
  column, `unique` on the full grain and `not_null` on every grain and count column. Source: R-04,
  R-05, layer-roles gold convention.

## Grain

- `fct_taxi_trips_daily_zone`: one row per (`pickup_date`, `pickup_location_id`). Alternatives
  considered: splitting each row by service type (rejected — the user chose the pooled grain), and
  keying by zone name (rejected — zone names are not unique across boroughs and the id is the natural
  key the lookup publishes).
- `fct_taxi_trips_monthly_service`: one row per (`month_start`, `service_type`). Alternative
  considered: a single pooled row per month (rejected — R-05 asks one row per service type).

## Schema

- models/marts: `gold` (chosen). Source: R-04, R-05, the request names gold as the layer.

## Rejected

- Deriving the marts from bronze directly — the gold layer reads only `ref()`, and the conformance
  rules would then exist twice.
- Emitting a zero row for a zone-day or month-service with no trips — the marts publish only periods
  and members that hold trips, and a zero row would overstate coverage.
- Dropping the cut-short month — the user chose to keep it marked incomplete.

## Consumers

- Analysts querying the sandbox; no model in the repository reads either mart yet and no schedule runs
  them.

## History

- 2026-12-14 — 0d813b06-7492-4929-843f-87a2503f948f — created — D-08..D-13 — terms: none new — approved: "Approve the design"