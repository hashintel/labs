SELECT
    s_suppkey,
    s_nationkey
FROM {{ source('tpch', 'supplier') }}
