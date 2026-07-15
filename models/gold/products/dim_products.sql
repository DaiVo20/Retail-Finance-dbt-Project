{{
    config(
        materialized='table'
    )
}}

with stg_products as (
    select * from {{ ref('stg_products') }}
),

dim_categories as (
    select * from {{ ref('dim_categories') }}
),

dim_suppliers as (
    select * from {{ ref('dim_suppliers') }}
),

final as (
    select
        md5(cast(p.product_id as varchar)) as product_key,
        p.product_id,
        p.product_name,
        p.sku,
        p.unit_price,
        p.cost_price,
        p.unit_price - p.cost_price as profit_margin,
        c.category_id,
        c.category_name,
        c.parent_category_id,
        s.supplier_id,
        s.supplier_name,
        s.contact_email as supplier_contact_email,
        s.country as supplier_country,
        s.rating as supplier_rating
    from stg_products p
    left join dim_categories c on p.category_id = c.category_id
    left join dim_suppliers s on p.supplier_id = s.supplier_id
)

select * from final
