SELECT
    ps_suppkey,
    ps_partkey,
    sum(ps_availqty) AS ps_availqty
FROM {{ source('tpch', 'partsupp') }}
GROUP BY ps_suppkey, ps_partkey
