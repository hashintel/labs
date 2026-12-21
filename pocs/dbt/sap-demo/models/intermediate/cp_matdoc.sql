WITH
    mat_ref AS (SELECT * FROM {{ ref('cp_site_materials') }}),

    step_matdoc_gate AS (
        SELECT i.*
        FROM {{ ref('stg_matdoc') }} AS i
        WHERE regexp_replace(trim(i."MATNR"), '^0+(.)', '\1') IN (SELECT "MATNR" FROM mat_ref)
    ),

    step_matdoc_norm AS (
        SELECT * REPLACE (
            regexp_replace(trim("MBLNR"), '^0+(.)', '\1') AS "MBLNR",
            regexp_replace(trim("MATNR"), '^0+(.)', '\1') AS "MATNR",
            regexp_replace(trim("EBELN"), '^0+(.)', '\1') AS "EBELN",
            regexp_replace(trim("EBELP"), '^0+(.)', '\1') AS "EBELP",
            regexp_replace(trim("AUFNR"), '^0+(.)', '\1') AS "AUFNR"
        ) FROM step_matdoc_gate
    ),

    step_matdoc_dedup AS (
        SELECT DISTINCT ON ("MBLNR", "MJAHR", "BUDAT", "ZEILE", "SHKZG") *
        FROM step_matdoc_norm
    )

SELECT * FROM step_matdoc_dedup
