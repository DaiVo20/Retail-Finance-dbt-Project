{{
    config(
        materialized='view'
    )
}}

with source as (
    select * from {{ ref('raw_products') }}
),

cleaned as (
    select
        product_id,
        trim(product_name) as product_name,
        category_id,
        supplier_id,
        sku,
        unit_price,
        cost_price,
        current_timestamp as updated_at  -- For SCD Type 2 snapshot tracking
    from source
    where product_id is not null
      and unit_price >= 0
      and cost_price >= 0
)

select * from cleaned
