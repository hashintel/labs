{{ config(meta=hash_graph.link('located-at', [
    hash_graph.left('production-order-item', '_sap_id', 'AFKO.AUFNR', 'Construct composite ID'),
    hash_graph.right('site', '_target_werks', 'T001W.WERKS', 'SQL expression'),
])) }}

WITH
    src AS (SELECT * FROM {{ ref('cp_afpo') }}),

    target AS (SELECT * FROM {{ ref('cp_t001w') }}),

    step_afpo_dwerk_filter AS (
        SELECT
            src._sap_id,
            target."WERKS" AS _target_werks
        FROM src
        INNER JOIN target ON trim(src."DWERK") = target."WERKS"
    )

SELECT * FROM step_afpo_dwerk_filter
