{% macro cents_to_dollars(column_name, precision=2) %}
    {#
    Convert cents (integer) to dollars (decimal).

    Args:
        column_name: Name of the column containing cent values
        precision: Number of decimal places (default: 2)

    Returns:
        Decimal value in dollars

    Example:
        {{ cents_to_dollars('amount_cents') }} as amount_dollars
        {{ cents_to_dollars('price_cents', 4) }} as price_dollars
    #}
    round({{ column_name }} / 100.0, {{ precision }})
{% endmacro %}
