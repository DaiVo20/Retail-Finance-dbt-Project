{{
    config(
        materialized='table'
    )
}}

with source as (
    select * from {{ ref('raw_categories') }}
),

final as (
    select
        category_id,
        trim(category_name) as category_name,
        parent_category_id
    from source
)

select * from final
