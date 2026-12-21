SELECT
    s_suppkey,
    s_name
FROM {{ source('tpch', 'supplier') }}
