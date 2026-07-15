# Retail Finance dbt Project

A reproducible local analytics project that models retail customers, products,
orders, inventory, and promotions with dbt Core and DuckDB. Static CSV fixtures
flow through bronze, silver, snapshot, gold, and mart layers.

This repository is a learning and demonstration environment, not a production
ingestion system or authoritative financial reporting source.

## Run locally

Requires `uv`, Python 3.10 or newer, and a POSIX-compatible shell. No external
database or cloud account is needed.

```bash
uv sync
uv run dbt deps
uv run dbt debug --profiles-dir .
uv run dbt seed --profiles-dir .
uv run dbt build --profiles-dir .
```

The checked-in profile writes to `retail_finance.duckdb`. Running `dbt seed`
explicitly creates the CSV-backed source tables before dbt builds the bronze
views. A successful build loads 11 seeds, updates 3 snapshots, materializes 31
models, and runs 192 data tests.

### Common commands

```bash
# Compile all SQL
uv run dbt compile --no-partial-parse --profiles-dir .

# Build one model with its upstream dependencies
uv run dbt build --select +monthly_revenue_summary --profiles-dir .

# Build models under a path with their tests
uv run dbt build --select path:models --profiles-dir .

# Refresh snapshots
uv run dbt snapshot --profiles-dir .

# Generate and serve dbt documentation
uv run dbt docs generate --profiles-dir .
uv run dbt docs serve --profiles-dir .

# Remove generated artifacts and downloaded packages
uv run dbt clean --profiles-dir .
```

After `dbt clean`, run `uv run dbt deps` before the next build.

## Architecture

```text
CSV fixtures
    │
    ▼
Seeds [default schema, 11 tables]
    │
    ▼
Bronze [bronze schema, 11 typed views]
    │
    ▼
Silver [silver schema, 6 cleaned views]
    │
    ├──────────────► Snapshots [snapshots schema, 3 SCD Type 2 tables]
    │                                      │
    └──────────────────────────────────────┤
                                           ▼
Gold [gold schema, 6 dimensions and 3 facts]
    │
    ▼
Marts [marts schema, 5 aggregate tables]
```

The custom `generate_schema_name` macro keeps these schema names instead of
dbt's default `<target_schema>_<custom_schema>` convention. Bronze and silver
models are views; gold and mart models are tables.

## Data and models

The 11 seed files contain 360 deterministic 2026 fixture rows covering
customers, regions, products, categories, suppliers, orders, order items,
payment methods, inventory snapshots, promotions, and promotion-product
mappings. See [`seeds/`](seeds/),
[`models/bronze/sources.yml`](models/bronze/sources.yml), and
[`models/bronze/schema.yml`](models/bronze/schema.yml) for the source contracts.

The main transformation stages are:

- `raw_*`: typed projections and model contracts over every seed entity.
- `stg_*`: cleaned customers, products, orders, order items, inventory, and
  promotions.
- Snapshots: check-strategy history for customers, products, and promotions.
- `dim_*`: current customer/product dimensions and category, supplier, region,
  and payment references.
- `fct_*`: order, order-line, and inventory-snapshot facts.

Snapshot tables retain Type 2 history through `dbt_valid_from` and
`dbt_valid_to`. Gold customer and product dimensions select the current record,
where `dbt_valid_to` is null. `dbt_utils.generate_surrogate_key` creates the
main dimension and fact keys.

### Business marts

| Model | Grain | Main metrics |
|---|---|---|
| `customer_lifetime_value` | Customer | Spend, frequency, tenure, recency, value tier |
| `product_performance` | Product | Units, revenue, discount, cost, profit, margin, rank |
| `monthly_revenue_summary` | Month | Revenue, orders, customers, growth, rolling averages |
| `inventory_turnover` | Product | Sales velocity, inventory value, days on hand, reorder state |
| `promotion_effectiveness` | Promotion | Sales lift, baseline, discount, profit, ROI, reach |

`analyses/revenue_analysis.sql` is an ad hoc monthly revenue and customer-cohort
query. Analyses compile but are not materialized by `dbt build`. Generate the
dbt documentation site for full model, column, test, and lineage details.

## Data quality and dependencies

The 192 data tests cover nullability, uniqueness, relationships, accepted
values, positive amounts, promotion date ranges, and snapshot current-record
integrity. Passing tests validate configured constraints, not every business
rule; see [Known limitations and issues](#known-limitations-and-issues).

Dependencies are pinned in [`packages.yml`](packages.yml) and
[`package-lock.yml`](package-lock.yml). `dbt_utils` supplies surrogate keys;
`dbt_expectations` is installed for future rules. Elementary and
`dbt_artifacts` models remain disabled until observability has a real consumer.

## Repository layout

```text
.
├── analyses/              # Ad hoc compiled analysis queries
├── macros/                # Project macros, including schema naming
├── models/
│   ├── bronze/            # Typed source views and contracts
│   ├── silver/            # Cleaned staging views
│   ├── gold/              # Dimensions and facts
│   └── marts/             # Business aggregates
├── seeds/                 # Static CSV fixtures
├── snapshots/             # SCD Type 2 definitions
├── tests/                 # Generic and singular data tests
├── dbt_project.yml        # Paths, hooks, schemas, materializations
├── packages.yml           # dbt package declarations
├── profiles.yml           # Local DuckDB target
└── pyproject.toml          # Python runtime dependencies
```

`retail_finance.duckdb`, `target/`, `logs/`, and `dbt_packages/` are generated
locally and are not project source.

## Development workflow

1. Add or update the smallest relevant model.
2. Document its grain and business meaning in the layer's `schema.yml`.
3. Add the minimum tests protecting its grain and business contract.
4. Run `dbt build --select <model>+ --profiles-dir .`.
5. Run the full build and documentation generation before merging.

Use `ref()` for project resources and `source()` for declared source relations
so dbt can build the dependency graph.

## Known limitations and issues

- This is a static, full-refresh demo without ingestion, orchestration, SLAs,
  freshness monitoring, incremental models, semantic models, exposures, dbt
  unit tests, or production deployment configuration.
- Gold customer and product dimensions expose current state only; snapshot
  history is not joined to facts by effective date. Inventory and promotion
  metrics also contain documented simplifying assumptions.
- The current audit found unresolved revenue reconciliation, promotion, and
  inventory-velocity defects. Do not use mart outputs for financial or
  operational decisions until they are resolved.

See the [visual repository and business-logic audit](PONYTAIL_AUDIT_REPORT.html)
for evidence and recommended fixes.

## Further documentation

- [Implementation plan](IMPLEMENTATION_PLAN.md)
- [Visual repository and business-logic audit](PONYTAIL_AUDIT_REPORT.html)
- Generated dbt docs: `uv run dbt docs generate --profiles-dir .`
