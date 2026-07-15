{% snapshot promotions_snapshot %}

{{
    config(
      target_schema='main_snapshots',
      unique_key='promotion_id',
      strategy='check',
      check_cols='all',
    )
}}

/*
  SCD Type 2 snapshot for promotions using check strategy.

  Strategy: check (all columns)
  - Compares hash of all columns to detect ANY changes
  - Creates new records when column values differ from last snapshot
  - No updated_at column needed - dbt compares actual values

  Tracked changes:
  - promotion_name: Campaign name updates
  - promotion_type: Type classification changes
  - discount_percentage: Discount rate adjustments
  - start_date: Campaign start modifications
  - end_date: Campaign end date changes

  Why check strategy for promotions:
  - Promotions may be adjusted without explicit update timestamps
  - Need to track ANY change to promotion terms for audit/compliance
  - Historical promotion effectiveness analysis requires complete history

  dbt maintains:
  - dbt_valid_from: When this version became active
  - dbt_valid_to: When this version expired (NULL for current)
  - dbt_scd_id: Unique identifier for each snapshot record
  - dbt_updated_at: When dbt detected the change
*/

select
    promotion_id,
    promotion_name,
    promotion_type,
    discount_percentage,
    start_date,
    end_date
from {{ ref('stg_promotions') }}

{% endsnapshot %}
