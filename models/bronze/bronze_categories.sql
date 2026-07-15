{{
  config(
    materialized='view',
    contract={
      'enforced': true
    }
  )
}}

select
  category_id,
  category_name,
  parent_category_id
from {{ source('seeds', 'categories') }}
