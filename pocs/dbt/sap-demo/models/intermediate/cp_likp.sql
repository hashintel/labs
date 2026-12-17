{{ config(meta=hash_graph.entity('delivery', [
    hash_graph.identity('VBELN', 'LIKP.VBELN', 'Normalize identifier'),
    hash_graph.property('delivery-number', 'VBELN', 'LIKP.VBELN', 'Normalize identifier'),
    hash_graph.property('delivery-type', 'LFART', 'LIKP.LFART'),
    hash_graph.property('shipping-point', 'VSTEL', [], 'Unavailable in mock'),
    hash_graph.property('incoterms', 'INCO1', [], 'Unavailable in mock'),
    hash_graph.property('scheduled-delivery-date', 'LFDAT', 'LIKP.LFDAT', data_type='date'),
    hash_graph.property('planned-goods-issue-date', 'WADAT', [], 'Unavailable in mock', data_type='date'),
    hash_graph.property('actual-goods-issue-date', 'WADAT_IST', [], 'Unavailable in mock', data_type='date'),
    hash_graph.property('picking-date', 'KODAT', [], 'Unavailable in mock', data_type='date'),
])) }}

WITH
    lips_keys_ref AS (SELECT * FROM {{ ref('cp_lips_keys') }}),

    step_likp_gate AS (
        SELECT i.*
        FROM {{ ref('stg_likp') }} AS i
        WHERE regexp_replace(trim(i."VBELN"), '^0+(.)', '\1') IN (SELECT "VBELN" FROM lips_keys_ref)
    ),

    step_likp_norm AS (
        SELECT * REPLACE (
            regexp_replace(trim("VBELN"), '^0+(.)', '\1') AS "VBELN",
            regexp_replace(trim("KUNNR"), '^0+(.)', '\1') AS "KUNNR"
        ) FROM step_likp_gate
    ),

    step_likp_dedup AS (
        SELECT DISTINCT ON ("VBELN") * FROM step_likp_norm
    )

SELECT * FROM step_likp_dedup
