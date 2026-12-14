---
intent: 0d813b06-7492-4929-843f-87a2503f948f
---

# Verification: silver trip conformance and gold revenue marts

`verdict: pending` at `4af9436`: slices `S-01`..`S-08` in execution; no verdict yet.

## Coverage

| Item | Evidence | Expected from | Result | At |
| --- | --- | --- | --- | --- |
| `R-01` one shared trip column list and grain across both services | `select service_type, count(*) from silver.int_taxi_trips group by 1` and an `information_schema.columns` read of the built relation | bronze trip table counts (34,049 / 681) profiled from the Domain before any model existed | `unrun` | — |
| `R-02` four lookups conformed by joins that drop and invent no trip | silver count and the null-description counts, recomputed from bronze directly | bronze left-join counts profiled from the Domain (unmatched payment 46, rate 1,896 + 46) | `unrun` | — |
| `R-03` revenue is `sum(total_amount)` with negatives kept | `min(total_amount)` and the negative-row count in silver, plus both gold revenue sums | bronze `sum(total_amount)` and negative counts (919,500.62; 409 + 4) | `unrun` | — |
| `R-04` daily zone mart at date × pickup zone, pooled | row count, date span, revenue, zone-key nulls, coverage sum and the grain test on the built mart | bronze daily rollup profiled from the Domain (909 rows, 7 dates) | `unrun` | — |
| `R-05` monthly service-type mart with completeness marker | two-row contents, revenue by service, grain test, marker value | bronze monthly rollup (904,100.37 / 15,400.25; 34,049 / 681) | `unrun` | — |
| `R-06` gold built from silver by aggregation alone | both gold revenue sums and the daily mart's `min`/`max` date | the silver revenue total and date window | `unrun` | — |

## Gate results

| Gate | Command | Exit | Outcome | At |
| --- | --- | --- | --- | --- |
| S-01 `project-config` | `python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/vdbt.py parse` | 0 | `RAN dbt parse → dev: dbt exited 0`; manifest holds 6 `bronze` sources and 0 models; `generate_schema_name` registered. Warning listed: 3 unused configuration paths (`models.transformation.staging`, `.intermediate`, `.marts`) because no model exists yet — expected at this slice. | `d22ddeb` |

## Discovery

- The repository has no `AGENTS.md`; it needs onboarding, which seeds the Domain's conventions (raised in the plan
  and told to the user at S-01).

## Execution evidence

### S-01 — dbt project config (prefactoring)

- Artifact: `transformation/dbt_project.yml`, `transformation/macros/generate_schema_name.sql` (verbatim copy,
  `diff` clean against the DuckDB family template), `transformation/models/sources.yml`, `.gitignore` (written by
  `ensure_gitignore.py --capability dbt`, exit 0, reported `updated .gitignore for runtime, dbt`).
- Check: `vdbt parse` exit 0 at `d22ddeb`; see Gate results.
- Raised: none.
- Limits: no model exists, so no data test was run and none is reported green; the three unused-config-path
  warnings are listed above and clear once the first model in each folder exists.