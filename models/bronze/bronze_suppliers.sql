{{
  config(
    materialized='view',
    contract={
      'enforced': true
    }
  )
}}

select
  supplier_id,
  supplier_name,
  contact_email,
  country,
  rating
from {{ source('seeds', 'suppliers') }}
