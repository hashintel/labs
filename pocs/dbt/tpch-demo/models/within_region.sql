SELECT
    n_nationkey,
    n_regionkey
FROM {{ source('tpch', 'nation') }}
