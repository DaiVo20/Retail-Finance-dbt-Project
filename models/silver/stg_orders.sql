{{
    config(
        materialized='view'
    )
}}

with source as (
    select * from {{ ref('raw_orders') }}
),

cleaned as (
    select
        order_id,
        customer_id,
        order_date,
        lower(trim(order_status)) as order_status,
        payment_method_id,
        shipping_address,
        shipping_city,
        shipping_state,
        shipping_zip,
        total_amount
    from source
    where order_id is not null
      and total_amount >= 0
)

select * from cleaned
