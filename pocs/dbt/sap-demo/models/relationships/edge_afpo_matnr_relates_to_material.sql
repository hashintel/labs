{{ config(meta=hash_graph.link('produces', [
    hash_graph.left('production-order-item', '_sap_id', 'AFKO.AUFNR', 'Construct composite ID'),
    hash_graph.right('material', 'MATNR', 'AFKO.PLNBEZ', 'Normalize identifier'),
])) }}

WITH
    src AS (SELECT * FROM {{ ref('cp_afpo') }}),

    target AS (SELECT * FROM {{ ref('cp_makt') }}),

    step_afpo_matnr_filter AS (
        SELECT src.* FROM src INNER JOIN target ON src."MATNR" = target."MATNR"
    )

SELECT * FROM step_afpo_matnr_filter
