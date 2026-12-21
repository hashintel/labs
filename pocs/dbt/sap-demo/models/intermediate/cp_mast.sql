WITH
    step_mast_norm AS (
        SELECT * REPLACE (
            regexp_replace(trim("MATNR"), '^0+(.)', '\1') AS "MATNR",
            regexp_replace(trim("STLNR"), '^0+(.)', '\1') AS "STLNR"
        ) FROM {{ ref('stg_mast') }}
    ),

    step_mast_dedup AS (
        SELECT DISTINCT ON ("MATNR", "WERKS", "STLAN") *
        FROM step_mast_norm
    )

SELECT * FROM step_mast_dedup
