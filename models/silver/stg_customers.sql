{{
    config(
        materialized='view'
    )
}}

with source as (
    select * from {{ ref('raw_customers') }}
),

cleaned as (
    select
        customer_id,
        trim(first_name) as first_name,
        trim(last_name) as last_name,
        lower(trim(email)) as email,
        trim(phone) as phone,
        trim(address) as address,
        trim(city) as city,
        trim(state) as state,
        trim(zip_code) as zip_code,
        region_id,
        customer_segment,
        registration_date,
        current_timestamp as updated_at  -- For SCD Type 2 snapshot tracking
    from source
    where customer_id is not null
        and email is not null
        and email like '%@%'
)

select * from cleaned
