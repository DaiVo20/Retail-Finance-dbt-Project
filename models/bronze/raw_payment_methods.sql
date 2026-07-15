{{
  config(
    materialized='view',
    contract={
      'enforced': true
    }
  )
}}

select
  payment_method_id,
  method_name,
  cast(processing_fee_pct as decimal(4,2)) as processing_fee_pct
from {{ source('seeds', 'payment_methods') }}
