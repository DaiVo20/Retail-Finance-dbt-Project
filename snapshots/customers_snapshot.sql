{% snapshot customers_snapshot %}

{{
    config(
      target_schema='main_snapshots',
      unique_key='customer_id',
      strategy='check',
      check_cols=[
        'first_name', 'last_name', 'email', 'phone', 'address', 'city',
        'state', 'zip_code', 'region_id', 'customer_segment', 'registration_date'
      ],
    )
}}

/*
  SCD Type 2 snapshot for customers using check strategy.

  Strategy: check
  - Compares explicit business attributes to detect changes
  - Creates new records only when those values change

  Tracked changes:
  - email: Customer email address (contact changes)
  - address, city, state, zip_code: Customer location (relocation tracking)
  - customer_segment: Customer classification (segment migration)

  dbt maintains:
  - dbt_valid_from: When this version became active
  - dbt_valid_to: When this version expired (NULL for current)
  - dbt_scd_id: Unique identifier for each snapshot record
  - dbt_updated_at: When dbt detected the change
*/

select
    customer_id,
    first_name,
    last_name,
    email,
    phone,
    address,
    city,
    state,
    zip_code,
    region_id,
    customer_segment,
    registration_date
from {{ ref('stg_customers') }}

{% endsnapshot %}
