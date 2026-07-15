# Retail Finance dbt Project

A local retail analytics project built with dbt Core and DuckDB. Static CSV
seeds feed a medallion-style model and a small set of business marts.

## Run locally

The checked-in profile writes to `retail_finance.duckdb` in the project root.

```bash
uv sync
uv run dbt deps
uv run dbt debug --profiles-dir .
uv run dbt build --profiles-dir .
```

`dbt build` seeds the 11 source tables, runs snapshots and models in dependency
order, and executes the configured tests.

## Data layers

- **Bronze**: typed views over the static seed tables.
- **Silver**: cleaned and conformed staging views.
- **Snapshots**: customer, product, and promotion history using dbt's `check`
  strategy on business attributes.
- **Gold**: current-state Type 1 dimensions sourced from the current snapshot
  row, plus table-materialized facts and reference dimensions.
- **Marts**: table-materialized business aggregates built from gold facts and
  dimensions where those models exist.

## Validate changes

```bash
uv run dbt compile --no-partial-parse --profiles-dir .
uv run dbt build --profiles-dir .
uv run dbt docs generate --profiles-dir .
```

## Scope

This is a reproducible local demonstration, not an ingestion system. Source
freshness is intentionally omitted because seed business dates are not load
timestamps. Installed packages provide reusable SQL, tests, and optional
observability foundations; only `dbt_utils.generate_surrogate_key` is currently
used. Elementary and dbt_artifacts models stay disabled until observability is
configured. The project does not include incremental or microbatch models,
semantic models, exposures, or dbt unit tests.
