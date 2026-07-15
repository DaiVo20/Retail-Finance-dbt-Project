{{
    config(
        materialized='table'
    )
}}

with stg_customers as (
    select * from {{ ref('stg_customers') }}
),

dim_regions as (
    select * from {{ ref('dim_regions') }}
),

final as (
    select
        md5(cast(c.customer_id as varchar)) as customer_key,
        c.customer_id,
        c.first_name,
        c.last_name,
        c.email,
        c.phone,
        c.address,
        c.city,
        c.state,
        c.zip_code,
        c.customer_segment,
        c.registration_date,
        r.region_id,
        r.region_name,
        r.country as region_country
    from stg_customers c
    left join dim_regions r on c.region_id = r.region_id
)

select * from final
