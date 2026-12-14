---
intent: 8a593909-b5d2-425e-9154-14178747d60a
artifacts: [stg_taxi_zone_lookup, stg_payment_type_ref, stg_rate_code_ref, stg_vendor_ref]
---

# silver lookups

## Decisions

- `D-01` Each lookup is a 1:1 staging model over its bronze table: rename to snake_case, cast the key to its integer type, and nothing else. `taxi_zone_lookup`→`stg_taxi_zone_lookup` (`location_id`, `borough`, `zone`, `service_zone`), `payment_type_ref`→`stg_payment_type_ref` (`payment_type_id`, `payment_type_name`), `rate_code_ref`→`stg_rate_code_ref` (`rate_code_id`, `rate_code_name`), `vendor_ref`→`stg_vendor_ref` (`vendor_id`, `vendor_name`). Source: R-05; `layer-roles.md` § Silver.
- `D-02` The bronze description columns (`payment_type_desc`, `rate_code_desc`) are published as `<subject>_name` so every lookup reads the same way to a consumer. Source: R-05.
- `D-03` No dedupe logic: the bronze keys carry no duplicate (Verification § Discovery), and a duplicate that appears later must fail the `unique` test rather than be silently collapsed. Source: R-05.
- `D-04` Each lookup is `access: protected` with `not_null` and `unique` on its key. No enforced contract: these are internal staging relations, and gold joins them. Source: R-05, R-08; `layer-roles.md` § 1.

## Artifacts

- `transformation/models/silver/stg_taxi_zone_lookup.sql` — `model`, `view`, relation `silver.stg_taxi_zone_lookup`; depends on `source('bronze', 'taxi_zone_lookup')`.
- `transformation/models/silver/stg_payment_type_ref.sql` — `model`, `view`, relation `silver.stg_payment_type_ref`; depends on `source('bronze', 'payment_type_ref')`.
- `transformation/models/silver/stg_rate_code_ref.sql` — `model`, `view`, relation `silver.stg_rate_code_ref`; depends on `source('bronze', 'rate_code_ref')`.
- `transformation/models/silver/stg_vendor_ref.sql` — `model`, `view`, relation `silver.stg_vendor_ref`; depends on `source('bronze', 'vendor_ref')`.
- `transformation/models/silver/lookups.yml` — the four models' properties: descriptions, declared `data_type`s, `not_null` and `unique` on each key.

## Rejected

- Adding an `unknown`/`-1` member row to each lookup — gold already left-joins and coalesces a missing description to `'Unknown'`, and a synthetic key would make the lookup disagree with the source of every zone id.
- Publishing the lookups as gold dimensions — the request asks silver to conform them, and no consumer outside the repository reads them yet.

## Consumers

- Both gold marts join these relations for zone, payment, rate-code and vendor descriptions.

## History

- 2026-12-14 — 8a593909 — initial design of the conformed lookups — D-01..D-04 — terms: none new (the Domain keeps no CONTEXT.md) — approved: "Do requirements, design and build without asking questions: make reasonable assumptions and document them in the repository."
