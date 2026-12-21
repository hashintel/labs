SELECT
    l_orderkey,
    l_linenumber,
    l_suppkey
FROM {{ source('tpch', 'lineitem') }}
