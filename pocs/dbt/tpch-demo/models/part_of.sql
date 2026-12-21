SELECT
    l_orderkey,
    l_linenumber
FROM {{ source('tpch', 'lineitem') }}
