{{
    config(
        materialized='table'
    )
}}

-- Promotion Effectiveness Analysis
-- Business metrics: promoted vs baseline sales, lift percentage, ROI, customer engagement

with promotion_products as (
    select
        pp.promotion_id,
        pp.product_id
    from {{ ref('raw_promotion_products') }} pp
),

promotions as (
    select
        p.promotion_id,
        p.promotion_name,
        p.promotion_type,
        p.discount_percentage,
        p.start_date,
        p.end_date,
        datediff('day', p.start_date, p.end_date) as promotion_duration_days
    from {{ ref('stg_promotions') }} p
),

-- Sales during promotion period for promoted products
promoted_sales as (
    select
        pp.promotion_id,
        oi.product_id,
        sum(oi.quantity) as units_sold,
        sum(oi.line_total) as gross_revenue,
        sum(oi.discount_amount) as total_discounts,
        count(distinct oi.order_id) as order_count,
        count(distinct o.customer_id) as unique_customers
    from promotion_products pp
    inner join promotions pr on pp.promotion_id = pr.promotion_id
    inner join {{ ref('stg_order_items') }} oi on pp.product_id = oi.product_id
    inner join {{ ref('stg_orders') }} o on oi.order_id = o.order_id
    where o.order_date between pr.start_date and pr.end_date
      and o.order_status not in ('cancelled')
    group by pp.promotion_id, oi.product_id
),

-- Baseline sales (same period prior year or average pre-promotion period)
-- ponytail: using 30-day pre-promotion period as baseline, real model could use prior year same period
baseline_sales as (
    select
        pp.promotion_id,
        oi.product_id,
        -- Normalize to daily rate then project to promotion duration
        (sum(oi.line_total) / 30.0) as daily_baseline_revenue,
        (sum(oi.quantity) / 30.0) as daily_baseline_units
    from promotion_products pp
    inner join promotions pr on pp.promotion_id = pr.promotion_id
    inner join {{ ref('stg_order_items') }} oi on pp.product_id = oi.product_id
    inner join {{ ref('stg_orders') }} o on oi.order_id = o.order_id
    where o.order_date between dateadd('day', -30, pr.start_date) and dateadd('day', -1, pr.start_date)
      and o.order_status not in ('cancelled')
    group by pp.promotion_id, oi.product_id
),

-- Product cost for ROI calculation
product_costs as (
    select
        product_id,
        cost_price
    from {{ ref('stg_products') }}
),

promotion_metrics as (
    select
        pr.promotion_id,
        pr.promotion_name,
        pr.promotion_type,
        pr.discount_percentage,
        pr.start_date,
        pr.end_date,
        pr.promotion_duration_days,

        -- Promoted sales metrics
        coalesce(sum(ps.units_sold), 0) as promoted_units_sold,
        coalesce(sum(ps.gross_revenue), 0) as promoted_gross_revenue,
        coalesce(sum(ps.total_discounts), 0) as total_discount_amount,
        coalesce(sum(ps.order_count), 0) as promoted_order_count,
        coalesce(max(ps.unique_customers), 0) as unique_customers_reached,

        -- Baseline metrics (projected to promotion duration)
        coalesce(sum(bs.daily_baseline_revenue * pr.promotion_duration_days), 0) as baseline_revenue,
        coalesce(sum(bs.daily_baseline_units * pr.promotion_duration_days), 0) as baseline_units,

        -- Cost calculations
        coalesce(sum(ps.units_sold * pc.cost_price), 0) as total_cost_of_goods

    from promotions pr
    left join promoted_sales ps on pr.promotion_id = ps.promotion_id
    left join baseline_sales bs on pr.promotion_id = bs.promotion_id and ps.product_id = bs.product_id
    left join product_costs pc on ps.product_id = pc.product_id
    group by
        pr.promotion_id,
        pr.promotion_name,
        pr.promotion_type,
        pr.discount_percentage,
        pr.start_date,
        pr.end_date,
        pr.promotion_duration_days
)

select
    promotion_id,
    promotion_name,
    promotion_type,
    discount_percentage,
    start_date,
    end_date,
    promotion_duration_days,

    -- Promoted performance metrics
    promoted_units_sold,
    promoted_gross_revenue,
    total_discount_amount,
    promoted_order_count,
    unique_customers_reached,

    -- Net revenue after discounts
    promoted_gross_revenue - total_discount_amount as promoted_net_revenue,

    -- Baseline metrics
    baseline_revenue,
    baseline_units,

    -- Incremental metrics (lift)
    promoted_gross_revenue - baseline_revenue as incremental_revenue,
    promoted_units_sold - baseline_units as incremental_units,

    -- Lift percentage = (promoted - baseline) / baseline * 100
    case
        when baseline_revenue > 0
        then round(((promoted_gross_revenue - baseline_revenue) / baseline_revenue) * 100, 2)
        else null
    end as revenue_lift_pct,

    case
        when baseline_units > 0
        then round(((promoted_units_sold - baseline_units) / baseline_units) * 100, 2)
        else null
    end as units_lift_pct,

    -- Cost and profitability
    total_cost_of_goods,
    (promoted_gross_revenue - total_discount_amount) - total_cost_of_goods as net_profit,

    -- ROI = (net profit - discount cost) / discount cost * 100
    -- Discount cost is the investment in the promotion
    case
        when total_discount_amount > 0
        then round((((promoted_gross_revenue - total_discount_amount) - total_cost_of_goods) / total_discount_amount) * 100, 2)
        else null
    end as promotion_roi_pct,

    -- Profit margin during promotion
    case
        when promoted_gross_revenue > 0
        then round((((promoted_gross_revenue - total_discount_amount) - total_cost_of_goods) / promoted_gross_revenue) * 100, 2)
        else 0
    end as promotion_profit_margin_pct,

    -- Average discount per order
    case
        when promoted_order_count > 0
        then round(total_discount_amount / promoted_order_count, 2)
        else 0
    end as avg_discount_per_order,

    -- Average order value during promotion
    case
        when promoted_order_count > 0
        then round(promoted_gross_revenue / promoted_order_count, 2)
        else 0
    end as avg_order_value,

    -- Customer acquisition cost (discount / new customers)
    -- ponytail: simplified - assumes all customers are new, real model needs customer history
    case
        when unique_customers_reached > 0
        then round(total_discount_amount / unique_customers_reached, 2)
        else 0
    end as cost_per_customer,

    -- Effectiveness rating
    case
        when promoted_gross_revenue = 0 then 'Failed - No Sales'
        when baseline_revenue = 0 then 'New Product Launch'
        when (promoted_gross_revenue - baseline_revenue) / baseline_revenue >= 0.5 then 'Highly Effective'
        when (promoted_gross_revenue - baseline_revenue) / baseline_revenue >= 0.25 then 'Effective'
        when (promoted_gross_revenue - baseline_revenue) / baseline_revenue >= 0.1 then 'Moderately Effective'
        when promoted_gross_revenue >= baseline_revenue then 'Marginally Effective'
        else 'Underperforming'
    end as effectiveness_rating,

    -- ROI rating
    case
        when total_discount_amount = 0 then 'No Discount Cost'
        when (((promoted_gross_revenue - total_discount_amount) - total_cost_of_goods) / total_discount_amount) >= 2.0 then 'Excellent ROI'
        when (((promoted_gross_revenue - total_discount_amount) - total_cost_of_goods) / total_discount_amount) >= 1.0 then 'Good ROI'
        when (((promoted_gross_revenue - total_discount_amount) - total_cost_of_goods) / total_discount_amount) >= 0 then 'Positive ROI'
        else 'Negative ROI'
    end as roi_rating,

    -- Promotion status
    case
        when current_date < start_date then 'Scheduled'
        when current_date between start_date and end_date then 'Active'
        else 'Completed'
    end as promotion_status

from promotion_metrics
order by start_date desc, promoted_gross_revenue desc
