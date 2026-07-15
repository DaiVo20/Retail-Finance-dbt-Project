{{
  config(
    materialized='view',
    contract={
      'enforced': true
    }
  )
}}

select
  customer_id,
  first_name,
  last_name,
  email,
  phone,
  address,
  city,
  state,
  cast(zip_code as varchar) as zip_code,
  region_id,
  registration_date,
  customer_segment
from {{ source('seeds', 'customers') }}
