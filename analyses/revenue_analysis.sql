-- Revenue Analysis
-- Demonstrates usage of custom macros and analytical patterns
-- This is an analysis file for exploration, not a materialized model

with order_summary as (
    select
        o.order_id,
        o.customer_id,
        o.order_date,
        o.order_status,
        date_trunc('month', o.order_date) as order_month,
        date_trunc('year', o.order_date) as order_year,
        o.total_amount,
        count(oi.order_item_id) as item_count,
        sum(oi.line_total) as calculated_revenue
    from {{ ref('stg_orders') }} o
    left join {{ ref('stg_order_items') }} oi
        on o.order_id = oi.order_id
    group by 1, 2, 3, 4, 5, 6, 7
),

monthly_revenue as (
    select
        order_month,
        count(distinct order_id) as order_count,
        count(distinct customer_id) as customer_count,
        sum(calculated_revenue) as total_revenue,
        avg(calculated_revenue) as avg_order_value,
        sum(item_count) as total_items_sold
    from order_summary
    where order_status != 'cancelled'
    group by 1
),

customer_lifetime_value as (
    select
        customer_id,
        -- Using surrogate key macro
        {{ dbt_utils.generate_surrogate_key(['customer_id']) }} as customer_sk,
        count(distinct order_id) as total_orders,
        sum(calculated_revenue) as lifetime_revenue,
        avg(calculated_revenue) as avg_order_value,
        min(order_date) as first_order_date,
        max(order_date) as last_order_date,
        datediff('day', min(order_date), max(order_date)) as customer_tenure_days
    from order_summary
    group by 1
),

-- Revenue cohort analysis by first order month
cohort_analysis as (
    select
        date_trunc('month', first_order_date) as cohort_month,
        count(distinct customer_id) as cohort_size,
        sum(lifetime_revenue) as cohort_revenue,
        avg(lifetime_revenue) as avg_customer_ltv,
        avg(total_orders) as avg_orders_per_customer
    from customer_lifetime_value
    group by 1
)

-- Final output combining all analyses
select
    'monthly_revenue' as analysis_type,
    order_month as period,
    total_revenue as metric_value,
    order_count as detail_1,
    customer_count as detail_2
from monthly_revenue

union all

select
    'cohort_ltv' as analysis_type,
    cohort_month as period,
    cohort_revenue as metric_value,
    cohort_size as detail_1,
    avg_orders_per_customer as detail_2
from cohort_analysis

order by analysis_type, period
