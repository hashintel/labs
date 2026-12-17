{{ config(meta=hash_graph.entity('bill-of-materials-item', [
    hash_graph.identity('_sap_id', ['STPO.STLKN', 'STPO.STLNR', 'STPO.STLTY'], 'Construct composite ID'),
    hash_graph.property('item-number', 'STLKN', 'STPO.STLKN'),
    hash_graph.property('component-quantity', 'MENGE', ['STPO.MEINS', 'STPO.MENGE'], quantity='MEINS'),
    hash_graph.property('scrap-percentage', 'AUSCH', [], 'Unavailable in mock', data_type='percentage'),
    hash_graph.property('item-category', 'POSTP', [], 'Unavailable in mock'),
    hash_graph.property('fixed-quantity-indicator', 'FMENG', [], 'Unavailable in mock'),
])) }}

WITH
    mast_ref AS (SELECT * FROM {{ ref('cp_mast') }}),

    step_stpo_gate AS (
        SELECT i.*
        FROM {{ ref('stg_stpo') }} AS i
        WHERE regexp_replace(trim(i."STLNR"), '^0+(.)', '\1') IN (SELECT "STLNR" FROM mast_ref)
    ),

    step_stpo_norm AS (
        SELECT * REPLACE (
            regexp_replace(trim("STLNR"), '^0+(.)', '\1') AS "STLNR",
            regexp_replace(trim("IDNRK"), '^0+(.)', '\1') AS "IDNRK"
        ) FROM step_stpo_gate
    ),

    step_stpo_id AS (
        SELECT DISTINCT ON (concat_ws('::', "STLTY", "STLNR", "STLKN"))

            concat_ws('::', "STLTY", "STLNR", "STLKN")::VARCHAR AS "_sap_id",
            *
        FROM step_stpo_norm
    )

SELECT * FROM step_stpo_id
