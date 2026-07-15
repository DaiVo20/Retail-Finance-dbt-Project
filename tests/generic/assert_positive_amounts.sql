{% test assert_positive_amounts(model, column_name, allow_zero=false) %}
    {#
    Custom test to ensure monetary amounts are positive.
    Fails if any records have negative values (or zero if not allowed).

    Args:
        model: The model being tested
        column_name: Name of the amount column
        allow_zero: Whether to allow zero values (default: false)

    Returns:
        Records where amounts are invalid (should be empty)

    Usage in schema.yml:
        tests:
          - assert_positive_amounts:
              arguments:
                column_name: total_amount
                allow_zero: true
    #}

    select
        *
    from {{ model }}
    where
        {{ column_name }} is not null
        and {{ column_name }} {% if allow_zero %}<{% else %}<={% endif %} 0

{% endtest %}
