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
  promotion_name,
  discount_pct,
  start_date,
  end_date,
  promotion_type
from {{ source('seeds', 'promotions') }}
