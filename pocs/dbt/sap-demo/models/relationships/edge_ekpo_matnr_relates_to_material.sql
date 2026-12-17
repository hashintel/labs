{{ config(meta=hash_graph.link('procures', [
    hash_graph.left('purchase-order-item', '_sap_id', ['EKPO.EBELN', 'EKPO.EBELP'], 'Construct composite ID'),
    hash_graph.right('material', 'MATNR', 'EKPO.MATNR', 'Normalize identifier'),
])) }}

WITH
    src AS (SELECT * FROM {{ ref('cp_ekpo') }}),

    target AS (SELECT * FROM {{ ref('cp_makt') }}),

    step_ekpo_matnr_filter AS (
        SELECT src.* FROM src INNER JOIN target ON src."MATNR" = target."MATNR"
    )

SELECT * FROM step_ekpo_matnr_filter
