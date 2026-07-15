{{
    config(
        materialized='table'
    )
}}

-- Customer Lifetime Value (CLV) Analysis
-- Business metrics: total spend, order frequency, average order value, customer tenure

with order_revenue as (
    select
        order_id,
        sum(line_total) as order_revenue
    from {{ ref('fct_order_items') }}
    group by order_id
),

customer_orders as (
    select
        o.customer_id,
        o.order_id,
        o.order_date,
        r.order_revenue
    from {{ ref('fct_orders') }} o
    inner join order_revenue r on o.order_id = r.order_id
    where o.order_status not in ('cancelled')
),

customer_metrics as (
    select
        c.customer_id,
        c.first_name,
        c.last_name,
        c.email,
        c.customer_segment,
        c.registration_date,

        -- Order metrics
        count(co.order_id) as total_orders,
        coalesce(sum(co.order_revenue), 0) as total_spend,
        coalesce(avg(co.order_revenue), 0) as avg_order_value,

        -- Date metrics
        min(co.order_date) as first_order_date,
        max(co.order_date) as last_order_date,

        -- Customer tenure in days
        datediff('day', c.registration_date, current_date) as days_since_registration,
        datediff('day', min(co.order_date), max(co.order_date)) as active_days

    from {{ ref('dim_customers') }} c
    left join customer_orders co on c.customer_id = co.customer_id
    group by
        c.customer_id,
        c.first_name,
        c.last_name,
        c.email,
        c.customer_segment,
        c.registration_date
)

select
    customer_id,
    first_name,
    last_name,
    email,
    customer_segment,
    registration_date,

    -- Order metrics
    total_orders,
    total_spend,
    avg_order_value,

    -- Date metrics
    first_order_date,
    last_order_date,
    days_since_registration,
    active_days,

    -- Calculated KPIs
    case
        when active_days > 0
        then round(cast(total_orders as decimal) / (active_days / 30.0), 2)
        else 0
    end as avg_orders_per_month,

    -- Customer value segmentation
    case
        when total_spend >= 1000 then 'High Value'
        when total_spend >= 500 then 'Medium Value'
        when total_spend >= 100 then 'Low Value'
        else 'Minimal Value'
    end as customer_value_tier,

    -- Recency indicator (days since last order)
    datediff('day', last_order_date, current_date) as days_since_last_order,

    case
        when last_order_date is null then 'Never Ordered'
        when datediff('day', last_order_date, current_date) <= 30 then 'Active'
        when datediff('day', last_order_date, current_date) <= 90 then 'At Risk'
        else 'Churned'
    end as recency_status

from customer_metrics
order by total_spend desc
