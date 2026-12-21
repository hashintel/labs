SELECT
    l_orderkey,
    l_linenumber,
    l_partkey
FROM {{ source('tpch', 'lineitem') }}
