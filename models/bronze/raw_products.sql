{{
  config(
    materialized='view',
    contract={
      'enforced': true
    }
  )
}}

select
  product_id,
  product_name,
  category_id,
  supplier_id,
  cast(unit_price as decimal(10,2)) as unit_price,
  cast(cost_price as decimal(10,2)) as cost_price,
  sku
from {{ source('seeds', 'products') }}
