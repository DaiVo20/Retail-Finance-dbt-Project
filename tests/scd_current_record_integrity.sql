with current_records as (
    select 'customers' as snapshot_name, cast(customer_id as varchar) as natural_key
    from {{ ref('customers_snapshot') }}
    where dbt_valid_to is null

    union all

    select 'products', cast(product_id as varchar)
    from {{ ref('products_snapshot') }}
    where dbt_valid_to is null

    union all

    select 'promotions', cast(promotion_id as varchar)
    from {{ ref('promotions_snapshot') }}
    where dbt_valid_to is null
)

select snapshot_name, natural_key
from current_records
group by snapshot_name, natural_key
having count(*) > 1
