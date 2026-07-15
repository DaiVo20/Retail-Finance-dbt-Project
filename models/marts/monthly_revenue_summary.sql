{{
    config(
        materialized='table'
    )
}}

-- Monthly Revenue Summary
-- Business metrics: monthly revenue trends, order volumes, growth rates, average order values

with order_revenue as (
    select
        order_id,
        sum(line_total) as order_revenue
    from {{ ref('fct_order_items') }}
    group by order_id
),

monthly_orders as (
    select
        date_trunc('month', o.order_date) as order_month,
        o.order_id,
        r.order_revenue,
        o.customer_id
    from {{ ref('fct_orders') }} o
    inner join order_revenue r on o.order_id = r.order_id
    where o.order_status not in ('cancelled')
),

monthly_aggregates as (
    select
        order_month,
        count(distinct order_id) as total_orders,
        count(distinct customer_id) as unique_customers,
        sum(order_revenue) as total_revenue,
        avg(order_revenue) as avg_order_value,
        min(order_revenue) as min_order_value,
        max(order_revenue) as max_order_value
    from monthly_orders
    group by order_month
),

monthly_with_previous as (
    select
        ma.*,
        -- Previous month metrics for growth calculations
        lag(total_revenue) over (order by order_month) as prev_month_revenue,
        lag(total_orders) over (order by order_month) as prev_month_orders,
        lag(unique_customers) over (order by order_month) as prev_month_customers,
        lag(avg_order_value) over (order by order_month) as prev_month_avg_order_value
    from monthly_aggregates ma
)

select
    order_month,

    -- Core metrics
    total_orders,
    unique_customers,
    total_revenue,
    avg_order_value,
    min_order_value,
    max_order_value,

    -- Customer behavior metrics
    -- Orders per customer (frequency)
    round(cast(total_orders as decimal) / nullif(unique_customers, 0), 2) as avg_orders_per_customer,

    -- Previous month metrics (for reference)
    prev_month_revenue,
    prev_month_orders,
    prev_month_customers,

    -- Month-over-month growth calculations
    -- Revenue growth % = (current - previous) / previous * 100
    case
        when prev_month_revenue > 0
        then round(((total_revenue - prev_month_revenue) / prev_month_revenue) * 100, 2)
        else null
    end as revenue_growth_pct,

    -- Revenue change (absolute)
    case
        when prev_month_revenue is not null
        then round(total_revenue - prev_month_revenue, 2)
        else null
    end as revenue_change_amount,

    -- Order volume growth %
    case
        when prev_month_orders > 0
        then round(((cast(total_orders as decimal) - prev_month_orders) / prev_month_orders) * 100, 2)
        else null
    end as orders_growth_pct,

    -- Customer growth %
    case
        when prev_month_customers > 0
        then round(((cast(unique_customers as decimal) - prev_month_customers) / prev_month_customers) * 100, 2)
        else null
    end as customers_growth_pct,

    -- Average order value growth %
    case
        when prev_month_avg_order_value > 0
        then round(((avg_order_value - prev_month_avg_order_value) / prev_month_avg_order_value) * 100, 2)
        else null
    end as aov_growth_pct,

    -- Cumulative metrics
    sum(total_revenue) over (order by order_month rows between unbounded preceding and current row) as cumulative_revenue,
    sum(total_orders) over (order by order_month rows between unbounded preceding and current row) as cumulative_orders,

    -- Rolling averages (3-month)
    avg(total_revenue) over (
        order by order_month
        rows between 2 preceding and current row
    ) as revenue_3month_avg,

    avg(cast(total_orders as decimal)) over (
        order by order_month
        rows between 2 preceding and current row
    ) as orders_3month_avg,

    -- Performance indicators
    case
        when prev_month_revenue is null then 'First Month'
        when total_revenue > prev_month_revenue then 'Growth'
        when total_revenue = prev_month_revenue then 'Flat'
        else 'Decline'
    end as revenue_trend,

    case
        when total_revenue >= 50000 then 'Excellent'
        when total_revenue >= 30000 then 'Good'
        when total_revenue >= 15000 then 'Fair'
        else 'Needs Improvement'
    end as performance_rating

from monthly_with_previous
order by order_month desc
