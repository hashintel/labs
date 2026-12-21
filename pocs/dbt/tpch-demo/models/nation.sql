SELECT
    n_nationkey,
    n_name
FROM {{ source('tpch', 'nation') }}
