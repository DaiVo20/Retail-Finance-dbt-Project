{% snapshot products_snapshot %}

{{
    config(
      target_schema='main_snapshots',
      unique_key='product_id',
      strategy='check',
      check_cols=[
        'product_name', 'category_id', 'supplier_id', 'sku', 'unit_price', 'cost_price'
      ],
    )
}}

/*
  SCD Type 2 snapshot for products using check strategy.

  Strategy: check
  - Compares explicit business attributes to detect changes
  - Creates new records only when those values change

  Tracked changes:
  - unit_price: Retail price changes (pricing adjustments)
  - cost_price: Cost basis changes (supplier pricing updates)
  - product_name: Product naming/branding changes

  dbt maintains:
  - dbt_valid_from: When this version became active
  - dbt_valid_to: When this version expired (NULL for current)
  - dbt_scd_id: Unique identifier for each snapshot record
  - dbt_updated_at: When dbt detected the change
*/

select
    product_id,
    product_name,
    category_id,
    supplier_id,
    sku,
    unit_price,
    cost_price
from {{ ref('stg_products') }}

{% endsnapshot %}
