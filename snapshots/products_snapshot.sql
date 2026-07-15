{% snapshot products_snapshot %}

{{
    config(
      target_schema='main_snapshots',
      unique_key='product_id',
      strategy='timestamp',
      updated_at='updated_at',
    )
}}

/*
  SCD Type 2 snapshot for products using timestamp strategy.

  Strategy: timestamp
  - Compares the updated_at timestamp from source to detect changes
  - Creates new records when updated_at is newer than the last snapshot

  Tracked changes:
  - unit_price: Retail price changes (pricing adjustments)
  - cost_price: Cost basis changes (supplier pricing updates)
  - product_name: Product naming/branding changes

  dbt maintains:
  - dbt_valid_from: When this version became active
  - dbt_valid_to: When this version expired (NULL for current)
  - dbt_scd_id: Unique identifier for each snapshot record
  - dbt_updated_at: Last update timestamp from source
*/

select
    product_id,
    product_name,
    category_id,
    supplier_id,
    sku,
    unit_price,
    cost_price,
    updated_at
from {{ ref('stg_products') }}

{% endsnapshot %}
