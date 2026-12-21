SELECT
    l_orderkey,
    l_linenumber,
    l_quantity,
    l_extendedprice
FROM {{ source('tpch', 'lineitem') }}
