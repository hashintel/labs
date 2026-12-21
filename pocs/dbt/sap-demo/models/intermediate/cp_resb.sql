WITH
    afko_ref AS (SELECT * FROM {{ ref('cp_afko') }}),

    step_resb_gate AS (
        SELECT i.* FROM {{ ref('stg_resb') }} AS i
        WHERE regexp_replace(trim(i."AUFNR"), '^0+(.)', '\1') IN (
                SELECT "AUFNR" FROM afko_ref
            )
    ),

    step_resb_norm AS (
        SELECT * REPLACE (
            regexp_replace(trim("MATNR"), '^0+(.)', '\1') AS "MATNR",
            regexp_replace(trim("AUFNR"), '^0+(.)', '\1') AS "AUFNR"
        ) FROM step_resb_gate
    ),

    step_resb_dedup AS (
        SELECT DISTINCT ON ("RSNUM", "RSPOS") *
        FROM step_resb_norm
    )

SELECT * FROM step_resb_dedup
