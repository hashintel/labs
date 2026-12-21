SELECT
    o_orderkey,
    o_totalprice
FROM {{ source('tpch', 'orders') }}
