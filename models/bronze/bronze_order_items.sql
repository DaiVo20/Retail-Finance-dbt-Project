{{
  config(
    materialized='view',
    contract={
      'enforced': true
    }
  )
}}

select
  order_item_id,
  order_id,
  product_id,
  quantity,
  unit_price,
  discount_amount,
  line_total
from {{ source('seeds', 'order_items') }}
