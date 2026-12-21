SELECT
    o_orderkey,
    o_custkey
FROM {{ source('tpch', 'orders') }}
