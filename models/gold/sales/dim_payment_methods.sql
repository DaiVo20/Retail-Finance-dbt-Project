{{
    config(
        materialized='table'
    )
}}

with source as (
    select * from {{ ref('raw_payment_methods') }}
),

final as (
    select
        payment_method_id,
        trim(method_name) as payment_method_name,
        processing_fee_pct
    from source
)

select * from final
