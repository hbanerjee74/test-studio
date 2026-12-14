---
intent: 0d813b06-7492-4929-843f-87a2503f948f
artifacts: [stg_yellow_tripdata, stg_green_tripdata, stg_taxi_zone_lookup, stg_payment_type_ref, stg_rate_code_ref, stg_vendor_ref, int_taxi_trips]
---

# Silver trip conformance

## Decisions

- `D-01` The silver layer is six staging models — one per bronze relation, reading `source()` only and
  renaming, casting and selecting — plus one intermediate model, `int_taxi_trips`, that unions the two
  services and joins the four lookups. Reason: the layer roles put a 1:1 source read in staging and
  every join in intermediate, and one trip grain needs the join. Source: R-01, layer-roles convention.
- `D-02` Both trip staging models rename their source columns to one shared trip vocabulary
  (`pickup_at`, `dropoff_at`, `vendor_id`, `payment_type`, `rate_code_id`, `pickup_location_id`,
  `dropoff_location_id`, the measure columns and `store_and_fwd_flag`), and every output expression is
  cast to its declared type. Reason: R-01 asks one shared column list, and DuckDB does not coerce a
  value to a declared type, so an uncast expression would land with the engine's own type. Source:
  R-01, DuckDB dialect card § Silent failures.
- `D-03` `int_taxi_trips` unions the two services with a `service_type` column, derives `pickup_date`
  and `dropoff_date` as `DATE` values cast from the timestamps, and null-fills the green-only
  `trip_type` code for yellow, so the relation carries exactly one column list for both services.
  Source: R-01.
- `D-04` The zone, payment-type, rate-code and vendor lookups are conformed onto the trip grain by
  left joins on their natural codes: the zone lookup twice, on pickup and on dropoff, publishing
  borough, zone and service zone for each. No inner join, no filter and no `coalesce` of a missing
  description to a placeholder: a code with no lookup entry keeps a NULL description. Source: R-02.
- `D-05` The silver relation carries no surrogate trip key and no uniqueness contract. Reason:
  staging carries no key and intermediate commits no grain contract, and the source has no duplicate
  trip records, so R-01's grain is proven by population conservation rather than by a key the source
  does not have. Alternative considered: an md5 surrogate over the business columns (rejected: it
  would invent a business key and would collide on legitimately identical trips). Source: R-01,
  layer-roles convention, profiling in the Verification.
- `D-06` Staging and intermediate models materialise as `view`; the gold marts materialise as `table`.
  Reason: the silver layer is cheap to re-derive on every read, while the marts are read repeatedly and
  aggregate the whole trip population. Source: derived.
- `D-07` Each staging model is named `stg_<bronze table>` and the intermediate model `int_taxi_trips`,
  matching the repository's greenfield prefix convention. Source: layer-roles convention.

## Grain

`int_taxi_trips` holds one row per trip record, for both services together. Alternatives considered:
one row per trip per date (rejected — no mart needs it, and it would duplicate the trip), and one row
per trip with a surrogate key (rejected by `D-05`).

## Schema

- models/staging: `silver` (chosen). Source: R-01, the request names silver as the layer.
- models/intermediate: `silver` (chosen). Source: R-01, same layer as staging.

## Rejected

- One wide model reading both bronze tables directly — the layer roles put a 1:1 source read in
  staging and every join in intermediate, and it would leave the source columns of the two services
  undocumented.
- Inner joins to the lookups — they would drop every trip whose code has no lookup entry, against
  R-02 (see the Verification profiling).
- Carrying the lookup descriptions from bronze with `coalesce` to a literal such as `'unknown'` — it
  would relabel a missing entry as data, against R-02.

## Consumers

- `fct_taxi_trips_daily_zone` and `fct_taxi_trips_monthly_service`, both `ref()`-ing this model.
- Analysts querying the sandbox; nothing in the repository or a schedule reads it yet.

## History

- 2026-12-14 — 0d813b06-7492-4929-843f-87a2503f948f — created — D-01..D-07 — terms: none new — approved: "Approve the design"