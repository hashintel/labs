SELECT
    p_partkey,
    p_name,
    p_brand
FROM {{ source('tpch', 'part') }}
