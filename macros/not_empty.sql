{% test not_empty (model) %}
    WITH row_count AS (
        SELECT COUNT(*) AS cnt
        FROM {{ model }}
    )
    SELECT 1
    FROM row_count
    WHERE cnt <= 0
{% endtest %}