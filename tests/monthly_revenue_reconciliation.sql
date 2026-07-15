with expected as (
    select
        date_trunc('month', i.order_date) as order_month,
        sum(i.line_total) as total_revenue
    from {{ ref('fct_order_items') }} i
    inner join {{ ref('fct_orders') }} o using (order_id)
    where o.order_status <> 'cancelled'
    group by 1
)

select coalesce(e.order_month, m.order_month) as order_month
from expected e
full outer join {{ ref('monthly_revenue_summary') }} m using (order_month)
where coalesce(e.total_revenue, 0) <> coalesce(m.total_revenue, 0)
