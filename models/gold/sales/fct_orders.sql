{{
    config(
        materialized='table'
    )
}}

with stg_orders as (
    select * from {{ ref('stg_orders') }}
),

dim_customers as (
    select * from {{ ref('dim_customers') }}
),

dim_payment_methods as (
    select * from {{ ref('dim_payment_methods') }}
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['o.order_id']) }} as order_key,
        o.order_id,
        o.order_date,
        o.order_status,
        c.customer_key,
        o.customer_id,
        pm.payment_method_id,
        pm.payment_method_name,
        o.shipping_address,
        o.shipping_city,
        o.shipping_state,
        o.shipping_zip,
        o.total_amount
    from stg_orders o
    left join dim_customers c on o.customer_id = c.customer_id
    left join dim_payment_methods pm on o.payment_method_id = pm.payment_method_id
)

select * from final
