{{
    config(
        materialized='table'
    )
}}

with source as (
    select * from {{ ref('raw_suppliers') }}
),

final as (
    select
        supplier_id,
        trim(supplier_name) as supplier_name,
        lower(trim(contact_email)) as contact_email,
        trim(country) as country,
        rating
    from source
)

select * from final
