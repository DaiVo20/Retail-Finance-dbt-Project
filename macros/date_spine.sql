{% macro date_spine(start_date, end_date) %}
    {#
    Generate a date dimension table with all dates between start and end.

    Args:
        start_date: Starting date (format: 'YYYY-MM-DD')
        end_date: Ending date (format: 'YYYY-MM-DD')

    Returns:
        CTE with date dimension including useful date attributes

    Example:
        with dates as (
            {{ date_spine('2020-01-01', '2025-12-31') }}
        )
        select * from dates
    #}
    with date_spine as (
        select
            date '{{ start_date }}' + interval (row_number() over () - 1) day as date_day
        from
            (select 1 from (values (1),(1),(1),(1),(1),(1),(1),(1),(1),(1)) as t1(c)
             cross join (values (1),(1),(1),(1),(1),(1),(1),(1),(1),(1)) as t2(c)
             cross join (values (1),(1),(1),(1),(1),(1),(1),(1),(1),(1)) as t3(c)
             cross join (values (1),(1),(1),(1),(1),(1),(1),(1),(1),(1)) as t4(c)) as numbers
        where date '{{ start_date }}' + interval (row_number() over () - 1) day <= date '{{ end_date }}'
    )
    select
        date_day,
        extract(year from date_day) as year,
        extract(month from date_day) as month,
        extract(day from date_day) as day,
        extract(dayofweek from date_day) as day_of_week,
        extract(quarter from date_day) as quarter,
        extract(dayofyear from date_day) as day_of_year,
        extract(week from date_day) as week_of_year,
        case when extract(dayofweek from date_day) in (0, 6) then true else false end as is_weekend,
        strftime(date_day, '%B') as month_name,
        strftime(date_day, '%A') as day_name
    from date_spine
{% endmacro %}
