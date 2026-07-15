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
  cast(unit_price as decimal(10,2)) as unit_price,
  cast(discount_amount as decimal(10,2)) as discount_amount,
  cast(line_total as decimal(10,2)) as line_total
from {{ source('seeds', 'order_items') }}
