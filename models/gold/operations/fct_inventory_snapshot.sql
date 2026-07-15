{{
    config(
        materialized='table'
    )
}}

with stg_inventory_snapshots as (
    select * from {{ ref('stg_inventory_snapshots') }}
),

dim_products as (
    select * from {{ ref('dim_products') }}
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['inv.snapshot_id']) }} as inventory_snapshot_key,
        inv.snapshot_id,
        inv.snapshot_date,
        p.product_key,
        inv.product_id,
        inv.quantity_on_hand,
        inv.reorder_point,
        inv.reorder_quantity,
        case
            when inv.quantity_on_hand <= inv.reorder_point then true
            else false
        end as needs_reorder,
        inv.quantity_on_hand * p.cost_price as inventory_value,
        p.supplier_id,
        p.supplier_name,
        p.category_id,
        p.category_name
    from stg_inventory_snapshots inv
    left join dim_products p on inv.product_id = p.product_id
)

select * from final
