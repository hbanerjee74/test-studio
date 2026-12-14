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
- `D-14` **Aborted — does not ship.** Both marts were to publish `revenue` as `decimal(18,2)`: each
  trip's `total_amount` cast to `decimal(18,2)` before the aggregate and the sum cast to
  `decimal(18,2)` again, with both contracts declaring `data_type: decimal(18,2)`. Reason it was
  proposed: a money measure summed as a binary float carries a tail that is not exact to the cent. The
  baseline publishes no production manifest and the merge-base commit `d9ff16a` holds no dbt project,
  so the contract delta could not be diffed and the retype was treated as breaking; the
  `breaking-contract` stop offered `abort` first and the user chose it, so the retype is withdrawn and
  `D-21` states what the marts publish instead. Supersedes, and is in turn superseded by, the `double`
  revenue type `D-11` and `D-13` published. Source: R-03, R-06, review finding; withdrawn by the user's
  breaking-contract answer "abort".
- `D-15` Each service's completeness window is computed from that service's own trips — the minimum
  and maximum pickup date grouped by `service_type` and joined to the month-service rows on
  `service_type` — so a service whose horizon starts late or ends early is marked incomplete
  independently of the other. Supersedes `D-10`, which pooled one window over both services and would
  mark a short service complete behind a longer one. Source: R-05, review finding accepted by the
  user.
- `D-16` `pickup_zone` and `pickup_borough` carry `not_null` at `severity: warn` on
  `fct_taxi_trips_daily_zone`, so an unmapped location id in a later load surfaces as a warning
  instead of blocking the build. Reason: the grain test cannot see an unmapped id, and the grain and
  count columns keep `error` severity. Source: R-04, review finding accepted by the user.
- `D-21` Both marts keep publishing `revenue` as `double` — the signed `sum` of each trip's
  `total_amount` over the grain — because retyping a published column is a breaking change and the user
  aborted that retype at the `breaking-contract` stop. The residual is accepted rather than hidden: the
  sum carries a binary-float tail beyond the cent, the column is documented as a float sum rather than
  as an exact money amount, and every check that reads it compares at two decimal places. Supersedes
  `D-14`; restores the revenue type `D-11` and `D-13` published. Source: R-03, R-06, user's
  breaking-contract answer "abort".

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
- Retyping `revenue` to `decimal(18,2)` (rejected by `D-21`) — exact to the cent, but retyping a
  published column is a breaking change, and the user aborted it rather than take an expand-contract
  migration for a mart nothing downstream reads yet.
- Keeping one pooled completeness window (rejected by `D-15`) — it reports a service complete
  whenever the longer of the two services covers the month.
- Failing the build on a NULL `pickup_zone` (rejected by `D-16`) — a future unmapped location id is
  a warning the reader should see, not a reason to withhold the whole mart.

## Consumers

- Analysts querying the sandbox; no model in the repository reads either mart yet and no schedule runs
  them.

## History

- 2026-12-14 — 0d813b06-7492-4929-843f-87a2503f948f — created — D-08..D-13 — terms: none new — approved: "Approve the design"
- 2026-12-14 — 0d813b06-7492-4929-843f-87a2503f948f — amended for the review findings: the
  completeness window made per service, the zone columns given a warn-level `not_null`, and the
  `revenue` retype withdrawn because it is a breaking change — D-15, D-16, D-21 (D-14 aborted) —
  terms: none new — approved: "approve" (design stop); breaking-contract answer: "abort" (rejected)