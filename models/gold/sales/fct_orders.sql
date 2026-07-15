{{
    config(
        materialized='incremental',
        incremental_strategy='microbatch',
        event_time='order_date',
        batch_size='day',
        begin='2020-01-01',
        lookback=0,
        unique_key='order_key'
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
        md5(cast(o.order_id as varchar)) as order_key,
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
    {% if is_incremental() %}
    where o.order_date >= '{{ event_time_start }}'
      and o.order_date < '{{ event_time_end }}'
    {% endif %}
)

select * from final
