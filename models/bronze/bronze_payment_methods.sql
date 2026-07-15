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
  processing_fee_pct
from {{ source('seeds', 'payment_methods') }}
