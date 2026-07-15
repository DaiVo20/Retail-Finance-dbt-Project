{% macro pivot_metric(
    table_name,
    row_field,
    column_field,
    metric_field,
    aggregation='sum'
) %}
    {#
    Generate a pivot table query dynamically based on distinct column values.

    Args:
        table_name: Source table/CTE name
        row_field: Field to use as row dimension
        column_field: Field to pivot into columns
        metric_field: Metric to aggregate
        aggregation: Aggregation function (sum, avg, max, min, count)

    Returns:
        SQL for pivot table with dynamic columns

    Example:
        {{ pivot_metric('sales_data', 'product_id', 'month', 'revenue', 'sum') }}
    #}

    {%- set column_query -%}
        select distinct {{ column_field }}
        from {{ table_name }}
        order by {{ column_field }}
    {%- endset -%}

    {%- set results = run_query(column_query) -%}

    {%- if execute -%}
        {%- set column_values = results.columns[0].values() -%}

        select
            {{ row_field }},
            {% for col_value in column_values %}
            {{ aggregation }}(
                case
                    when {{ column_field }} = '{{ col_value }}'
                    then {{ metric_field }}
                end
            ) as {{ aggregation }}_{{ col_value | replace(' ', '_') | replace('-', '_') | lower }}
            {% if not loop.last %},{% endif %}
            {% endfor %}
        from {{ table_name }}
        group by {{ row_field }}

    {%- else -%}
        -- Pivot macro requires compilation context
        select null as placeholder
    {%- endif -%}

{% endmacro %}
