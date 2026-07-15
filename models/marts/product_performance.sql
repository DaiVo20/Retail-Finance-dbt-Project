{{
    config(
        materialized='table'
    )
}}

-- Product Performance Analysis
-- Business metrics: revenue, units sold, profit margin, performance rankings

with product_sales as (
    select
        oi.product_id,
        oi.quantity,
        oi.line_total,
        oi.discount_amount,
        o.order_status,
        o.order_date
    from {{ ref('stg_order_items') }} oi
    inner join {{ ref('stg_orders') }} o on oi.order_id = o.order_id
    where o.order_status not in ('cancelled')
),

product_metrics as (
    select
        p.product_id,
        p.product_name,
        p.sku,
        c.category_name,
        s.supplier_name,
        p.unit_price,
        p.cost_price,

        -- Sales metrics
        count(distinct ps.order_date) as days_with_sales,
        coalesce(sum(ps.quantity), 0) as total_units_sold,
        coalesce(sum(ps.line_total), 0) as total_revenue,
        coalesce(sum(ps.discount_amount), 0) as total_discounts_given,
        coalesce(avg(ps.quantity), 0) as avg_quantity_per_order,

        -- Cost and profit calculations
        coalesce(sum(ps.quantity * p.cost_price), 0) as total_cost,
        coalesce(sum(ps.line_total) - sum(ps.quantity * p.cost_price), 0) as total_profit

    from {{ ref('stg_products') }} p
    left join product_sales ps on p.product_id = ps.product_id
    left join {{ ref('dim_categories') }} c on p.category_id = c.category_id
    left join {{ ref('dim_suppliers') }} s on p.supplier_id = s.supplier_id
    group by
        p.product_id,
        p.product_name,
        p.sku,
        c.category_name,
        s.supplier_name,
        p.unit_price,
        p.cost_price
)

select
    product_id,
    product_name,
    sku,
    category_name,
    supplier_name,
    unit_price,
    cost_price,

    -- Sales metrics
    total_units_sold,
    total_revenue,
    total_discounts_given,
    total_cost,
    total_profit,
    days_with_sales,
    avg_quantity_per_order,

    -- Calculated KPIs
    -- Profit margin % = (profit / revenue) * 100
    case
        when total_revenue > 0
        then round((total_profit / total_revenue) * 100, 2)
        else 0
    end as profit_margin_pct,

    -- Markup % = (unit_price - cost_price) / cost_price * 100
    case
        when cost_price > 0
        then round(((unit_price - cost_price) / cost_price) * 100, 2)
        else 0
    end as markup_pct,

    -- Discount penetration % = discounts / gross revenue * 100
    case
        when (total_revenue + total_discounts_given) > 0
        then round((total_discounts_given / (total_revenue + total_discounts_given)) * 100, 2)
        else 0
    end as discount_penetration_pct,

    -- Average revenue per sale day
    case
        when days_with_sales > 0
        then round(total_revenue / days_with_sales, 2)
        else 0
    end as avg_daily_revenue,

    -- Performance rankings (higher rank = better performance)
    row_number() over (order by total_revenue desc) as revenue_rank,
    row_number() over (order by total_units_sold desc) as units_sold_rank,
    row_number() over (order by total_profit desc) as profit_rank,

    -- Performance tiers
    case
        when total_revenue >= 5000 then 'Top Performer'
        when total_revenue >= 2000 then 'Strong Performer'
        when total_revenue >= 500 then 'Average Performer'
        when total_revenue > 0 then 'Low Performer'
        else 'No Sales'
    end as performance_tier

from product_metrics
order by total_revenue desc
