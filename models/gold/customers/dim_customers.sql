{{
    config(
        materialized='table'
    )
}}

with current_customers as (
    select *
    from {{ ref('customers_snapshot') }}
    where dbt_valid_to is null
),

dim_regions as (
    select * from {{ ref('dim_regions') }}
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['c.customer_id']) }} as customer_key,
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
    from current_customers c
    left join dim_regions r on c.region_id = r.region_id
)

select * from final
