SELECT
    r_regionkey,
    r_name
FROM {{ source('tpch', 'region') }}
