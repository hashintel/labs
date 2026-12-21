-- At fractional scale dbgen can repeat a supplier/part pair. Preserve every unit,
-- but emit exactly one directed link per pair.
WITH
    expected AS (
        SELECT
            ps_suppkey,
            ps_partkey,
            sum(ps_availqty) AS units
        FROM {{ source('tpch', 'partsupp') }}
        GROUP BY ps_suppkey, ps_partkey
    ),

    actual AS (
        SELECT
            left_id::BIGINT AS ps_suppkey,
            right_id::BIGINT AS ps_partkey,
            json_extract_string(
                properties, '$.value."https://example.org/@tpch/types/property-type/available-stock/".value'
            )::BIGINT AS units
        FROM {{ ref('links') }}
        WHERE link_type = 'https://example.org/@tpch/types/entity-type/supplies/v/1'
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
