{% test source_count_matches(model, source_schema='', source_table='', where_clause='', source_count_sql='') %}
{#
    Test to verify row count matches between the view and its source table(s)
    Step 2: Check Count - Count matches for both source and target
    
    Usage (single source):
      - source_count_matches:
          arguments:
            source_schema: "cp_master_data.customer_stage"
            source_table: "direct_customer_profile"
            where_clause: "odq_changemode <> 'D'"  # optional

    Usage (multi-source UNION ALL — provide raw SQL returning source_row_count):
      - source_count_matches:
          arguments:
            source_count_sql: |
              SELECT (SELECT COUNT(*) FROM schema.table1 WHERE ...) +
                     (SELECT COUNT(*) FROM schema.table2 WHERE ...) as source_row_count
#}

WITH model_count AS (
    SELECT COUNT(*) as model_row_count
    FROM {{ model }}
),
source_count AS (
    {% if source_count_sql %}
    {{ source_count_sql }}
    {% else %}
    SELECT COUNT(*) as source_row_count
    FROM {{ source_schema }}.{{ source_table }}
    {% if where_clause %} WHERE {{ where_clause }} {% endif %}
    {% endif %}
),
comparison AS (
    SELECT 
        m.model_row_count,
        s.source_row_count,
        m.model_row_count - s.source_row_count as row_difference,
        CASE 
            WHEN m.model_row_count = s.source_row_count THEN 'PASS'
            ELSE 'FAIL'
        END as test_status
    FROM model_count m
    CROSS JOIN source_count s
)

SELECT 
    *,
    'Expected: ' || source_row_count || ', Got: ' || model_row_count as error_message
FROM comparison
WHERE row_difference != 0  -- Test fails if counts don't match

{% endtest %}