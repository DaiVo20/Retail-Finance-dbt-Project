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
  cast(rating as decimal(2,1)) as rating
from {{ source('seeds', 'suppliers') }}
