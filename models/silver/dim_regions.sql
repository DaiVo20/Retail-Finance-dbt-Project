{{
    config(
        materialized='table'
    )
}}

with source as (
    select * from {{ ref('raw_regions') }}
),

final as (
    select
        region_id,
        trim(region_name) as region_name,
        trim(country) as country
    from source
)

select * from final
