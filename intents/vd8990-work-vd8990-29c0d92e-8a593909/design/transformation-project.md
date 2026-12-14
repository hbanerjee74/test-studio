---
intent: 8a593909-b5d2-425e-9154-14178747d60a
artifacts: [models/silver, models/gold, dbt_project, sources, macros/generate_schema_name]
---

# transformation project

## Decisions

- `D-01` The dbt project sits at `transformation/` with `dbt_project.yml` named `taxi_trips`, `config-version: 2`, and `profile: "{{ env_var('DBT_PROFILE_NAME', 'default') }}"`. The runtime resolves this path and supplies the profile, so the project names no target of its own and commits no `profiles.yml`. Source: R-01; `DBT_PROJECT_MISSING: no dbt_project.yml in /workspace/transformation`; `_shared/platforms/duckdb_local/dialect.md` § dbt targets.
- `D-02` Layers follow the request's medallion names: `bronze` is `input` (dlt landing, read only), `silver` is `internal`, `gold` is `boundary`. Source: R-01; `_shared/references/guides/layer-roles.md` § 2.
- `D-03` Folder schemas are recorded in `## Schema` below and written once in `dbt_project.yml` as each folder's `+schema`, never on a model. `macros/generate_schema_name.sql` is copied verbatim from the engine family template so a configured node lands in its named schema without the target-schema prefix. Source: R-01; `_shared/references/guides/schema-choice.md` § What authoring does; `_shared/platforms/_family/duckdb/dbt-project-config.md`.
- `D-04` Staging and lookup models materialise as `view`; `silver.trips` and both gold marts materialise as `table`. The dataset is a weekly extract rebuilt whole on every run, so nothing is incremental and no state carries between runs. Source: R-01, R-08.
- `D-05` `access:` is explicit on every model: staging and `silver.trips` are `protected`, both gold marts are `public` with `contract: {enforced: true}` and a `data_type` on every column. Gold is the boundary layer and owes a contract; silver is internal and owes none, but `silver.trips` still enforces its contract so its shape cannot drift under gold. Source: R-04, R-08; `layer-roles.md` § 1.
- `D-06` The six bronze relations are declared once, in `models/sources.yml`, as source `bronze` with `schema: bronze`, naming no `database`/`catalog`. Source: R-02; `_shared/platforms/duckdb_local/dbt.md` § Project config; `dialect.md` § dbt targets.
- `D-07` No `packages.yml`: uniqueness, not-null and relationship checks use dbt's built-in generic tests, and grain and conservation checks are singular SQL tests under `transformation/tests/`. Nothing is installed into the runtime. Source: R-08.
- `D-08` Naming: `stg_<bronze table>` for staging models, the bare subject name (`trips`) for the conformed silver relation, and the subject name for gold marts (`daily_zone_revenue`, `monthly_service_summary`). Source: R-01, R-03.
- `D-09` The project carries no orchestration, exposure or semantic-layer artefact: none was requested and the repository declares no such path. Source: requirement § Out of scope.
- `D-10` The assumptions the user asked to be recorded live in `transformation/README.md`: the grain, the measures, the keep-every-row rule, the null and edge-period treatments, and how to run the project. A reader of the code finds them beside it rather than only in the Intent's design records. Source: request ("make reasonable assumptions and document them in the repository").

## Rejected

- Landing the models in the Domain's primary schema — the request names silver and gold, and separate schemas keep the boundary layer distinguishable.
- A `dim_`-prefixed duplicate of each lookup — the staging models already rename and cast 1:1, so a second model would repeat them without adding a decision.
- `dbt_utils` for `unique_combination_of_columns` — an extra package on the runtime for a check a singular test proves.

## Artifacts

- `transformation/dbt_project.yml` — `project-config`; names the project, its profile variable, the folder schemas of D-03 and the per-folder materialisation of D-04.
- `transformation/macros/generate_schema_name.sql` — `macro`, copied verbatim from the engine-family template (`_shared/platforms/_family/duckdb/templates/generate_schema_name.sql`), so a configured node lands in its named schema with no target-schema prefix.
- `transformation/models/sources.yml` — `sources`; the six bronze relations of D-06.
- `transformation/README.md` — project documentation of D-10.
- `transformation/models/silver/`, `transformation/models/gold/`, `transformation/tests/` — the models are owned by their own records; the singular tests are owned by `transformation-tests.md`.

## Consumers

- Analysts and future marts reading the Domain's DuckDB database; nothing outside this repository reads these relations yet.

## Schema

- models/silver: `silver` (default). Source: R-01
- models/gold: `gold` (default). Source: R-01

## History

- 2026-12-14 — 8a593909 — initial design of the transformation project — D-01..D-10 — terms: none new — approved: "Do requirements, design and build without asking questions: make reasonable assumptions and document them in the repository."
