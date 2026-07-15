{{
  config(
    materialized='view',
    contract={
      'enforced': true
    }
  )
}}

select
  promotion_id,
  product_id
from {{ source('seeds', 'promotion_products') }}
