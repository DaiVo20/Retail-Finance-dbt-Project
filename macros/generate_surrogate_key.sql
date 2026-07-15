{% macro generate_surrogate_key(field_list) %}
    {#
    Generate a surrogate key by hashing the concatenated field values.

    Args:
        field_list: List of column names to include in the hash

    Returns:
        MD5 hash of concatenated field values as surrogate key

    Example:
        {{ generate_surrogate_key(['customer_id', 'order_id']) }}
    #}
    md5(
        {% for field in field_list %}
            coalesce(cast({{ field }} as varchar), '')
            {% if not loop.last %}|| '|' || {% endif %}
        {% endfor %}
    )
{% endmacro %}
