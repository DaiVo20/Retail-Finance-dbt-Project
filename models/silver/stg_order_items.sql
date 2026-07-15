{{
    config(
        materialized='view'
    )
}}

with source as (
    select * from {{ ref('raw_order_items') }}
),

cleaned as (
    select
        order_item_id,
        order_id,
        product_id,
        quantity,
        cast(unit_price as decimal(10,2)) as unit_price,
        cast(discount_amount as decimal(10,2)) as discount_amount,
        cast(quantity * unit_price - discount_amount as decimal(10,2)) as line_total
    from source
    where quantity > 0
      and unit_price >= 0
      and discount_amount >= 0
)

select * from cleaned
