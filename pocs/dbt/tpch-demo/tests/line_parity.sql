-- Every order line must survive projection, including its order relationship.
WITH
    expected AS (
        SELECT
            concat(l_orderkey, ':', l_linenumber) AS left_id,
            l_orderkey::VARCHAR AS right_id
        FROM {{ source('tpch', 'lineitem') }}
    ),

    actual AS (
        SELECT
            left_id,
            right_id
        FROM {{ ref('links') }}
        WHERE link_type = 'https://example.org/@tpch/types/entity-type/part-of/v/1'
    )

(
    SELECT * FROM expected
    EXCEPT ALL
    SELECT * FROM actual
)
UNION ALL
(
    SELECT * FROM actual
    EXCEPT ALL
    SELECT * FROM expected
)
