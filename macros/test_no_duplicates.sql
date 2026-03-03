{% test no_duplicates(model, column_list) %}
{#
    Custom test to verify no duplicate rows exist based on a list of key columns.
    Returns duplicate groups — test fails if any duplicates are found.

    Usage (single column):
      tests:
        - no_duplicates:
            name: duplicate_check_myview
            meta:
              description: "Duplicate check: my_id must be unique"
              test_category: duplicate_check
            arguments:
              column_list:
                - my_id

    Usage (composite key):
      tests:
        - no_duplicates:
            name: duplicate_check_myview
            meta:
              description: "Duplicate check: col_a + col_b must be unique"
              test_category: duplicate_check
            arguments:
              column_list:
                - col_a
                - col_b
#}

-- Single-pass duplicate detection: no GROUP BY shuffle, one full scan only.
-- COUNT(*) vs COUNT(DISTINCT composite_key) — O(n), no cluster-wide shuffle.
WITH counts AS (
    SELECT
        COUNT(*) AS total_rows,
        COUNT(DISTINCT concat_ws('||',
            {% for col in column_list %}cast({{ col }} as string){% if not loop.last %}, {% endif %}{% endfor %}
        )) AS distinct_key_count
    FROM {{ model }}
)
SELECT
    total_rows,
    distinct_key_count,
    total_rows - distinct_key_count AS duplicate_count,
    'Duplicates found on key ({{ column_list | join(" + ") }}): '
        || cast((total_rows - distinct_key_count) as string) || ' duplicate row(s)' AS error_message
FROM counts
WHERE total_rows > distinct_key_count

{% endtest %}
