SELECT
    c_custkey,
    c_nationkey
FROM {{ source('tpch', 'customer') }}
