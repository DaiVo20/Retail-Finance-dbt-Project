{{
    config(
        materialized='view'
    )
}}

-- Test model demonstrating custom macro usage

with source as (
    select * from {{ ref('raw_promotions') }}
),

enhanced as (
    select
        -- Use custom surrogate key macro
        {{ generate_surrogate_key(['promotion_id']) }} as promotion_sk,

        promotion_id,
        promotion_name,
        promotion_type,

        -- Use cents_to_dollars macro to convert amounts
        {{ cents_to_dollars('discount_amount') }} as discount_amount_dollars,

        discount_percentage,
        start_date,
        end_date,
        is_active
    from source
    where promotion_id is not null
)

select * from enhanced
