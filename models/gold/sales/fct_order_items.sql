{{
    config(
        materialized='incremental',
        incremental_strategy='microbatch',
        event_time='order_date',
        batch_size='day',
        begin='2020-01-01',
        lookback=0,
        unique_key='order_item_key'
    )
}}

with stg_order_items as (
    select * from {{ ref('stg_order_items') }}
),

stg_orders as (
    select * from {{ ref('stg_orders') }}
),

fct_orders as (
    select * from {{ ref('fct_orders') }}
),

dim_products as (
    select * from {{ ref('dim_products') }}
),

final as (
    select
        md5(cast(oi.order_item_id as varchar)) as order_item_key,
        oi.order_item_id,
        fo.order_key,
        oi.order_id,
        o.order_date,
        p.product_key,
        oi.product_id,
        oi.quantity,
        oi.unit_price,
        oi.discount_amount,
        oi.line_total,
        p.cost_price,
        oi.quantity * p.cost_price as line_cost,
        oi.line_total - (oi.quantity * p.cost_price) as line_profit
    from stg_order_items oi
    inner join stg_orders o on oi.order_id = o.order_id
    left join fct_orders fo on oi.order_id = fo.order_id
    left join dim_products p on oi.product_id = p.product_id
    {% if is_incremental() %}
    where o.order_date >= '{{ event_time_start }}'
      and o.order_date < '{{ event_time_end }}'
    {% endif %}
)

select * from final
