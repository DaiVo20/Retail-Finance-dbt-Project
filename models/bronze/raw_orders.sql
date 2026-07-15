{{
  config(
    materialized='view',
    contract={
      'enforced': true
    }
  )
}}

select
  order_id,
  customer_id,
  order_date,
  order_status,
  payment_method_id,
  shipping_address,
  shipping_city,
  shipping_state,
  cast(shipping_zip as varchar) as shipping_zip,
  cast(total_amount as decimal(10,2)) as total_amount
from {{ source('seeds', 'orders') }}
