# Implementation Plan

## Goal

Maintain a reproducible local dbt + DuckDB project that demonstrates a tested
medallion pipeline and SCD history without claiming production ingestion or
features that are not implemented.

## Implemented architecture

```text
CSV seeds
  -> bronze views
  -> silver staging views
  -> check-strategy snapshots
  -> gold tables
  -> mart tables
```

| Layer | Responsibility | Materialization |
|---|---|---|
| Seeds | Static retail fixture data | DuckDB tables |
| Bronze | Typed source projection | View |
| Silver | Cleaning and conformance | View |
| Snapshots | Customer, product, and promotion history | Snapshot |
| Gold | Current dimensions, reference dimensions, and facts | Table |
| Marts | Business-facing aggregates | Table |

Customer and product snapshots use the `check` strategy with explicit business
attributes. Gold customer and product dimensions expose only the current
snapshot record (`dbt_valid_to is null`), so they behave as Type 1 dimensions
while snapshot tables retain Type 2 history. Promotions retain history in their
snapshot; no gold promotion dimension is currently required.

Marts depend on gold facts and dimensions where a matching gold model exists.
They may still use silver or bronze models for entities that have no gold model,
such as promotion mappings.

## Validation

The maintained validation path is:

```bash
uv sync
uv run dbt deps
uv run dbt compile --no-partial-parse --profiles-dir .
uv run dbt build --profiles-dir .
uv run dbt docs generate --profiles-dir .
```

Coverage includes built-in generic tests, project generic tests for amount and
date rules, and a singular test that prevents multiple current records per
snapshot natural key. Focused unit tests protect mart calculations where a
green schema test alone would not prove the business result.

## Production migration decision

Keep the portfolio project deterministic and full-refresh. For a production
deployment, make order facts incremental on `updated_at` with a bounded lookback
for late-arriving changes, then rebuild affected monthly partitions. Join facts
to customer and product snapshots using `dbt_valid_from` and `dbt_valid_to` when
historical attribute accuracy becomes a reporting requirement. These changes
belong in the production adapter and orchestration environment, not in the
small static DuckDB fixture.

## Intentional scope boundaries

- `dbt_utils` supplies surrogate keys; no other dbt package is required.
- No source freshness checks; static seed business dates are not ingestion
  timestamps.
- No incremental or microbatch materializations; the local data volume does not
  justify their state and complexity.
- No semantic models, metrics, or exposures until a concrete consumer requires
  them.
- No performance benchmark or production SLA; this repository targets local,
  deterministic execution.

## Completion criteria

- All 11 seeds load.
- Bronze, silver, snapshots, gold, and marts build in dependency order.
- Current gold dimensions contain one row per natural key.
- Generic, relationship, business-rule, and snapshot-current-record tests pass.
- Compilation and documentation generation complete without project warnings.
