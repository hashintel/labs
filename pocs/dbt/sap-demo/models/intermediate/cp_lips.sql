WITH
    likp_ref AS (SELECT * FROM {{ ref('cp_likp') }}),

    mat_ref AS (SELECT * FROM {{ ref('cp_site_materials') }}),

    step_lips_gate AS (
        SELECT i.* FROM {{ ref('stg_lips') }} AS i
        WHERE regexp_replace(trim(i."VBELN"), '^0+(.)', '\1') IN (
                SELECT "VBELN" FROM likp_ref
            ) AND regexp_replace(trim(i."MATNR"), '^0+(.)', '\1') IN (SELECT "MATNR" FROM mat_ref)
    ),

    step_lips_norm AS (
        SELECT * REPLACE (
            regexp_replace(trim("VBELN"), '^0+(.)', '\1') AS "VBELN",
            regexp_replace(trim("POSNR"), '^0+(.)', '\1') AS "POSNR",
            regexp_replace(trim("MATNR"), '^0+(.)', '\1') AS "MATNR",
            regexp_replace(trim("VGBEL"), '^0+(.)', '\1') AS "VGBEL",
            regexp_replace(trim("VGPOS"), '^0+(.)', '\1') AS "VGPOS"
        ) FROM step_lips_gate
    ),

    step_lips_dedup AS (
        SELECT DISTINCT ON ("VBELN", "POSNR") *
        FROM step_lips_norm
    )

SELECT * FROM step_lips_dedup
