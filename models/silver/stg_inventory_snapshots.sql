{{
    config(
        materialized='view'
    )
}}

with source as (
    select * from {{ ref('raw_inventory_snapshots') }}
),

cleaned as (
    select
        snapshot_id,
        product_id,
        snapshot_date,
        quantity_on_hand,
        reorder_point,
        reorder_quantity
    from source
    where snapshot_id is not null
      and quantity_on_hand >= 0
)

select * from cleaned
