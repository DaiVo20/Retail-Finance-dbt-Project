# Retail Finance dbt Project

dbt project for retail finance data transformation with DuckDB backend.

## Setup

```bash
# Install dependencies
uv sync

# Configure profile (copy and edit with your settings)
cp profiles.yml ~/.dbt/profiles.yml

# Run dbt
uv run dbt debug
uv run dbt run
```

## Architecture

Medallion architecture:
- **bronze**: Raw data views
- **silver**: Cleaned/conformed data views
- **gold**: Business logic tables
- **marts**: Analytics-ready tables
