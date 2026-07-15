{% snapshot customers_snapshot %}

{{
    config(
      target_schema='main_snapshots',
      unique_key='customer_id',
      strategy='timestamp',
      updated_at='updated_at',
    )
}}

/*
  SCD Type 2 snapshot for customers using timestamp strategy.

  Strategy: timestamp
  - Compares the updated_at timestamp from source to detect changes
  - Creates new records when updated_at is newer than the last snapshot

  Tracked changes:
  - email: Customer email address (contact changes)
  - address, city, state, zip_code: Customer location (relocation tracking)
  - customer_segment: Customer classification (segment migration)

  dbt maintains:
  - dbt_valid_from: When this version became active
  - dbt_valid_to: When this version expired (NULL for current)
  - dbt_scd_id: Unique identifier for each snapshot record
  - dbt_updated_at: Last update timestamp from source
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
    registration_date,
    updated_at
from {{ ref('stg_customers') }}

{% endsnapshot %}
