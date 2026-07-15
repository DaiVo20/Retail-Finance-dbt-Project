{{
  config(
    materialized='view',
    contract={
      'enforced': true
    }
  )
}}

select
  region_id,
  region_name,
  country
from {{ source('seeds', 'regions') }}
