{{
    config(
        materialized='view'
    )
}}

with source as (
    select * from {{ ref('raw_promotions') }}
),

cleaned as (
    select
        promotion_id,
        trim(promotion_name) as promotion_name,
        trim(promotion_type) as promotion_type,
        discount_pct as discount_percentage,
        start_date,
        end_date
    from source
    where promotion_id is not null
      and discount_pct >= 0
      and discount_pct <= 100
      and start_date <= end_date
)

select * from cleaned
