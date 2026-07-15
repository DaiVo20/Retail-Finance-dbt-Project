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
  cast(discount_pct as decimal(5,2)) as discount_pct,
  start_date,
  end_date,
  promotion_type
from {{ source('seeds', 'promotions') }}
