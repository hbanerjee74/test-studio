---
intent: 0d813b06-7492-4929-843f-87a2503f948f
kinds: [transformation]
stop-design: approved
stop-design-words: "approve"
stop-breaking-contract: rejected
stop-breaking-contract-words: "abort"
stop-ship: approved
stop-ship-words: "approve"
---

# Requirement: Conformed silver trip model and gold revenue marts over the bronze taxi tables

## Ask

The user asked for silver and gold dbt models over the `bronze` tables that already exist in the Domain
DuckDB database: conform the yellow and green trip tables to one trip grain with shared column names,
conform the `taxi_zone_lookup`, `payment_type_ref`, `rate_code_ref` and `vendor_ref` lookups onto that
grain, and add at least two gold aggregate marts — a daily zone revenue mart and a monthly service-type
summary.

Consumers are analysts and later marts reading the gold relations in the Intent's sandbox; nothing is
scheduled by this Requirement.

Sources read for these numbers (as they ran):

- `lakehouse_schema` target `domain`, `schemaName: bronze`, `objectType: columns` — 6 relations:
  `bronze.yellow_tripdata`, `bronze.green_tripdata`, `bronze.taxi_zone_lookup`,
  `bronze.payment_type_ref`, `bronze.rate_code_ref`, `bronze.vendor_ref`.
- `lakehouse_query` target `domain` over both trip tables unioned: yellow 34,049 trips, green 681 trips,
  both 2024-01-08 to 2024-01-14 (7 distinct pickup dates); `sum(total_amount)` yellow 904,100.37,
  green 15,400.25, combined 919,500.62; `count(passenger_count)` yellow 32,532, green 635 (combined
  33,167, so 1,563 rows have no passenger count); negative `total_amount` yellow 409, green 4.
- `lakehouse_query` target `domain`, left joins of each trip table to the four lookups: unmapped pickup
  zone 0 and unmapped dropoff zone 0 in both services; unmatched vendor 0 in both; unmatched
  `payment_type` 0 yellow and 46 green (all 46 are NULL in the source); unmatched `RatecodeID` 1,896
  yellow (1,517 NULL plus 379 rows coded 99) and 46 green (all NULL).
- `lakehouse_query` target `domain`, daily pickup-date × pickup-zone rollup of both services pooled:
  909 rows, 7 dates, `sum(total_amount)` 919,500.62, no NULL pickup zone.

## Requirements

- `R-01` A silver relation holds one row per trip record across both services, with one shared column
  list — same names and types for yellow and green — carrying the trip measures, the pickup and dropoff
  location ids, the vendor, payment-type, rate-code and trip-type codes, `service_type`, and the
  pickup and dropoff timestamps and dates — accepted when `select service_type, count(*) from
  silver.taxi_trips group by 1` returns yellow 34,049 and green 681 (34,730 total) and a
  `information_schema.columns` read shows one non-nullable-free column list where neither service
  contributes a column the other lacks — source: request
- `R-02` The zone, payment-type, rate-code and vendor lookups are conformed onto that grain by joins
  that drop no trip and invent none: every one of the 34,730 rows survives with its trip measures
  unchanged, and a row whose source code has no lookup entry carries a NULL conformed description
  rather than being filtered, relabelled or merged — accepted when the silver count stays 34,730,
  `count(*) filter (where vendor_name is null)` and both zone-name null counts are 0, and the
  null description counts are exactly payment_type 46 (green), rate_code 1,896 yellow plus 46 green —
  source: request
- `R-03` Revenue is `sum(total_amount)` over every trip, with negative amounts kept — accepted when
  `min(total_amount) < 0` holds in silver (409 yellow plus 4 green rows are negative) and the gold
  relations' revenue sums to 919,500.62 — source: user answer (total_amount)
- `R-04` A gold daily mart holds one row per pickup date and pickup zone with the two services pooled
  by zone-day, publishing trip count, revenue and the count of trips carrying a passenger count —
  accepted when the relation returns 909 rows over 7 dates (2024-01-08 to 2024-01-14) totalling
  919,500.62 of revenue, a uniqueness test on (date, zone) passes with 0 duplicates, no zone key is
  NULL, and the passenger-count coverage column sums to 33,167 — source: user answer (date × pickup
  zone, pooled) and default (coverage)
- `R-05` A gold monthly mart holds one row per month and service type, publishing trip count, revenue,
  the passenger-count coverage column, and a period-completeness marker — accepted when the relation
  returns 2 rows for 2024-01 with revenue 904,100.37 (yellow) and 15,400.25 (green), trip counts
  34,049 and 681, a uniqueness test on (month, service_type) passes with 0 duplicates, and the
  completeness marker is false on both rows because the window holds 7 of January's 31 days —
  source: user answer (keep and mark incomplete)
- `R-06` Both gold relations are built from the silver relation by aggregation alone, so the daily
  mart's revenue and the monthly mart's revenue each sum to the silver total, and no gold row exists
  for a pickup date or month outside the silver window — accepted when both gold revenue sums equal
  919,500.62 and `min(date)` / `max(date)` on the daily mart are 2024-01-08 and 2024-01-14 —
  source: derived

## Business decisions

| Decision | Value | Source |
| --- | --- | --- |
| Revenue measure | `sum(total_amount)`, not the fare-component sum (which would give 934,761.37) | user answer |
| Rows included | all 34,730 trips, negative amounts included (no filter) | default |
| Partial month reporting | keep the cut-short January 2024 and mark it incomplete | user answer |
| Daily mart grain | one row per pickup date × pickup zone, yellow and green pooled | user answer |
| Zone attribution | pickup zone (TLC convention; every pickup location maps to a zone) | default |
| Monthly mart grain | one row per month × service type | request |
| Silver grain | one row per trip record | request |
| Coverage over `passenger_count` | publish the count of rows carrying it beside every aggregate over it | default |
| Revenue column type | `double` — the source `total_amount` summed as a float; the retype to an exact `decimal(18,2)` was declined as a breaking change | user answer (breaking-contract "abort") |

## Out of scope

- The six `bronze` relations and their data: read-only here, not modelled, not rewritten, not
  re-ingested (no `ingestion` kind).
- No schedule, job or orchestration item (no `orchestration` kind): the marts are built in the sandbox
  only.
- No semantic-layer or ontology document: the repository has no `logical-model/` or `ontology/`
  directory at HEAD.
- No published model changes: the repository holds no dbt project or model at HEAD `d9ff16a`, so no
  existing relation's shape, test or contract is altered.

## Open questions

None: every number-changing branch above is tagged with a source.