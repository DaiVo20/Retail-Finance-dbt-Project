{{
    config(
        materialized='table'
    )
}}

-- Inventory Turnover Analysis
-- Business metrics: stock turnover rates, days of inventory, sales velocity

with product_sales as (
    select
        oi.product_id,
        sum(oi.quantity) as total_units_sold,
        count(distinct oi.order_date) as days_with_sales,
        datediff('day', min(oi.order_date), max(oi.order_date)) + 1 as elapsed_sales_days,
        min(oi.order_date) as first_sale_date,
        max(oi.order_date) as last_sale_date
    from {{ ref('fct_order_items') }} oi
    inner join {{ ref('fct_orders') }} o on oi.order_id = o.order_id
    where o.order_status not in ('cancelled')
    group by oi.product_id
),

latest_inventory as (
    select
        inv.product_id,
        inv.quantity_on_hand,
        inv.reorder_point,
        inv.reorder_quantity,
        inv.snapshot_date
    from {{ ref('fct_inventory_snapshot') }} inv
    inner join (
        select
            product_id,
            max(snapshot_date) as max_snapshot_date
        from {{ ref('fct_inventory_snapshot') }}
        group by product_id
    ) latest on inv.product_id = latest.product_id
               and inv.snapshot_date = latest.max_snapshot_date
),

product_inventory_metrics as (
    select
        p.product_id,
        p.product_name,
        p.sku,
        p.category_name,
        p.unit_price,
        p.cost_price,

        -- Inventory data
        coalesce(li.quantity_on_hand, 0) as current_stock_qty,
        coalesce(li.reorder_point, 0) as reorder_point,
        coalesce(li.reorder_quantity, 0) as reorder_quantity,
        li.snapshot_date as last_snapshot_date,

        -- Sales data
        coalesce(ps.total_units_sold, 0) as total_units_sold,
        coalesce(ps.days_with_sales, 0) as days_with_sales,
        coalesce(ps.elapsed_sales_days, 0) as elapsed_sales_days,
        ps.first_sale_date,
        ps.last_sale_date

    from {{ ref('dim_products') }} p
    left join latest_inventory li on p.product_id = li.product_id
    left join product_sales ps on p.product_id = ps.product_id
)

select
    product_id,
    product_name,
    sku,
    category_name,
    unit_price,
    cost_price,

    -- Inventory metrics
    current_stock_qty,
    reorder_point,
    reorder_quantity,
    last_snapshot_date,

    -- Sales metrics
    total_units_sold,
    days_with_sales,
    elapsed_sales_days,
    first_sale_date,
    last_sale_date,

    -- Inventory value metrics
    round(current_stock_qty * cost_price, 2) as inventory_value_at_cost,
    round(current_stock_qty * unit_price, 2) as inventory_value_at_retail,

    -- Sales velocity (units per day)
    case
        when elapsed_sales_days > 0
        then round(cast(total_units_sold as decimal) / elapsed_sales_days, 2)
        else 0
    end as avg_units_sold_per_day,

    -- Inventory turnover ratio = units sold / average inventory
    -- Using current stock as proxy for average inventory (ponytail: simplified, real calc needs avg over period)
    case
        when current_stock_qty > 0
        then round(cast(total_units_sold as decimal) / current_stock_qty, 2)
        else 0
    end as inventory_turnover_ratio,

    -- Days of inventory on hand = current stock / daily sales rate
    case
        when total_units_sold > 0 and elapsed_sales_days > 0
        then round(current_stock_qty / (cast(total_units_sold as decimal) / elapsed_sales_days), 1)
        else null
    end as days_of_inventory_on_hand,

    -- Stock-to-sales ratio (how many days of sales are covered by current stock)
    case
        when elapsed_sales_days > 0 and total_units_sold > 0
        then round((current_stock_qty * elapsed_sales_days) / cast(total_units_sold as decimal), 1)
        else null
    end as stock_to_sales_ratio,

    -- Reorder indicators
    case
        when current_stock_qty = 0 then 'Out of Stock'
        when current_stock_qty <= reorder_point then 'Reorder Now'
        when current_stock_qty <= (reorder_point * 1.5) then 'Monitor Closely'
        else 'Adequate Stock'
    end as stock_status,

    -- Turnover performance tiers
    case
        when current_stock_qty > 0 and total_units_sold = 0 then 'No Movement'
        when current_stock_qty = 0 then 'N/A - Out of Stock'
        when cast(total_units_sold as decimal) / current_stock_qty >= 10 then 'Very High Turnover'
        when cast(total_units_sold as decimal) / current_stock_qty >= 5 then 'High Turnover'
        when cast(total_units_sold as decimal) / current_stock_qty >= 2 then 'Moderate Turnover'
        when cast(total_units_sold as decimal) / current_stock_qty >= 1 then 'Low Turnover'
        else 'Very Low Turnover'
    end as turnover_tier,

    -- Days since last sale (freshness indicator)
    case
        when last_sale_date is not null
        then datediff('day', last_sale_date, current_date)
        else null
    end as days_since_last_sale,

    -- Inventory health score (0-100)
    -- ponytail: simplified scoring model, real model would use weighted factors
    case
        when current_stock_qty = 0 then 0
        when total_units_sold = 0 then 20
        when cast(total_units_sold as decimal) / current_stock_qty >= 5 then 100
        when cast(total_units_sold as decimal) / current_stock_qty >= 2 then 80
        when cast(total_units_sold as decimal) / current_stock_qty >= 1 then 60
        else 40
    end as inventory_health_score

from product_inventory_metrics
order by inventory_turnover_ratio desc
