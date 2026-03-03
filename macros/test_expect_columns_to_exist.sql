{% test expect_columns_to_exist(model, column_list) %}
{#
    Custom test: verifies that every column in column_list is present in the model.
    Uses adapter.get_columns_in_relation — works on Databricks/Spark (no information_schema).
    Only MISSING columns are flagged (extra columns in the view are ignored).
    On failure each row shows: view_name, missing_column.

    Usage:
      tests:
        - expect_columns_to_exist:
            column_list:
              - col1
              - col2
#}

{%- if execute -%}
    {%- set actual_cols = adapter.get_columns_in_relation(model)
                          | map(attribute='name')
                          | map('lower')
                          | list -%}
    {%- set expected_cols = column_list | map('lower') | list -%}
    {%- set missing = [] -%}
    {%- for col in expected_cols -%}
        {%- if col not in actual_cols -%}
            {%- do missing.append(col) -%}
        {%- endif -%}
    {%- endfor -%}

    {% if missing | length > 0 %}
    select
        cast('{{ model.identifier }}' as string) as view_name,
        exploded.missing_column
    from (
        {% for col in missing %}
        select cast('{{ col }}' as string) as missing_column
        {% if not loop.last %}union all{% endif %}
        {% endfor %}
    ) exploded
    {% else %}
    select
        cast(null as string) as view_name,
        cast(null as string) as missing_column
    where 1 = 0
    {% endif %}
{%- endif -%}

{% endtest %}
