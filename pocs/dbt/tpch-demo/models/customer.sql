SELECT
    c_custkey,
    c_name,
    c_mktsegment
FROM {{ source('tpch', 'customer') }}
