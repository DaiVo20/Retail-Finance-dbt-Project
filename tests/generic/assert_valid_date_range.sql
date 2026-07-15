{% test assert_valid_date_range(model, start_date_col, end_date_col) %}
    {#
    Custom test to ensure end_date is after start_date.
    Fails if any records have end_date <= start_date.

    Args:
        model: The model being tested
        start_date_col: Name of the start date column
        end_date_col: Name of the end date column

    Returns:
        Records where end_date is not after start_date (should be empty)

    Usage in schema.yml:
        tests:
          - assert_valid_date_range:
              arguments:
                start_date_col: created_at
                end_date_col: updated_at
    #}

    select
        *
    from {{ model }}
    where
        {{ end_date_col }} is not null
        and {{ start_date_col }} is not null
        and {{ end_date_col }} <= {{ start_date_col }}

{% endtest %}
