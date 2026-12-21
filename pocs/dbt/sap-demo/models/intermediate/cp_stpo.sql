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

    step_stpo_dedup AS (
        SELECT DISTINCT ON ("STLTY", "STLNR", "STLKN") *
        FROM step_stpo_norm
    )

SELECT * FROM step_stpo_dedup
