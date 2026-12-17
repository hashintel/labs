{{ config(meta=hash_graph.entity('bill-of-materials', [
    hash_graph.identity('_sap_id', ['STKO.STLAL', 'STKO.STLNR'], 'Construct composite ID'),
    hash_graph.property('bom-number', 'STLNR', 'STKO.STLNR', 'Normalize identifier'),
    hash_graph.property('bom-category', 'STLTY', 'STKO.STLTY'),
    hash_graph.property('base-quantity', 'BMENG', ['STKO.BMEIN', 'STKO.BMENG'], quantity='BMEIN'),
    hash_graph.property('unit-of-measure', 'BMEIN', 'STKO.BMEIN'),
    hash_graph.property('bom-status', 'LKENZ', [], 'Unavailable in mock'),
    hash_graph.property('alternative-bom', 'STLAL', 'STKO.STLAL'),
])) }}

WITH
    mast_ref AS (SELECT * FROM {{ ref('cp_mast') }}),

    step_stko_gate AS (
        SELECT i.*
        FROM {{ ref('stg_stko') }} AS i
        WHERE regexp_replace(trim(i."STLNR"), '^0+(.)', '\1') IN (SELECT "STLNR" FROM mast_ref)
    ),

    step_stko_norm AS (
        SELECT * REPLACE (
            regexp_replace(trim("STLNR"), '^0+(.)', '\1') AS "STLNR"
        ) FROM step_stko_gate
    ),

    step_stko_id AS (
        SELECT DISTINCT ON (concat_ws('::', "STLNR", "STLAL"))

            concat_ws('::', "STLNR", "STLAL")::VARCHAR AS "_sap_id",
            *
        FROM step_stko_norm
    )

SELECT * FROM step_stko_id
