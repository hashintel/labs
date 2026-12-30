WITH
    afko_ref AS (SELECT * FROM {{ ref('cp_afko') }}),

    step_afpo_gate AS (
        SELECT i.* FROM {{ ref('stg_afpo') }} AS i
        WHERE regexp_replace(trim(i."AUFNR"), '^0+(.)', '\1') IN (
                SELECT "AUFNR" FROM afko_ref
            )
    ),

    step_afpo_norm AS (
        SELECT * REPLACE (
            regexp_replace(trim("AUFNR"), '^0+(.)', '\1') AS "AUFNR",
            regexp_replace(trim("MATNR"), '^0+(.)', '\1') AS "MATNR"
        ) FROM step_afpo_gate
    ),

    step_afpo_dedup AS (
        SELECT DISTINCT ON ("AUFNR", "POSNR") *
        FROM step_afpo_norm
    )

SELECT * FROM step_afpo_dedup
