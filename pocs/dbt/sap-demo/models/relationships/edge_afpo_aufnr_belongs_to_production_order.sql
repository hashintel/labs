{{ config(meta=hash_graph.link('has-line-item', [
    hash_graph.left('production-order', 'AUFNR', 'AFKO.AUFNR', 'Normalize identifier'),
    hash_graph.right('production-order-item', '_sap_id', 'AFKO.AUFNR', 'Construct composite ID'),
])) }}

WITH
    src AS (SELECT * FROM {{ ref('cp_afpo') }}),

    target AS (SELECT * FROM {{ ref('cp_afko') }}),

    step_afpo_aufnr_filter AS (
        SELECT src.* FROM src INNER JOIN target ON src."AUFNR" = target."AUFNR"
    )

SELECT * FROM step_afpo_aufnr_filter
