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

    step_stko_dedup AS (
        SELECT DISTINCT ON ("STLNR", "STLAL") *
        FROM step_stko_norm
    )

SELECT * FROM step_stko_dedup
