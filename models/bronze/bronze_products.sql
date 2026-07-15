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
  unit_price,
  cost_price,
  sku
from {{ source('seeds', 'products') }}
