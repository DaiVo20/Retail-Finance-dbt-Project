{{
  config(
    materialized='view',
    contract={
      'enforced': true
    }
  )
}}

select
  snapshot_id,
  product_id,
  snapshot_date,
  quantity_on_hand,
  reorder_point,
  reorder_quantity
from {{ source('seeds', 'inventory_snapshots') }}
