WITH
    vbak_ref AS (SELECT * FROM {{ ref('cp_vbak') }}),

    likp_ref AS (SELECT * FROM {{ ref('cp_likp') }}),

    step_kna1_gate AS (
        SELECT i.* FROM {{ ref('stg_kna1') }} AS i
        WHERE regexp_replace(trim(i."KUNNR"), '^0+(.)', '\1') IN (
                SELECT "KUNNR" FROM vbak_ref
                UNION
                SELECT "KUNNR" FROM likp_ref
            )
    ),

    step_kna1_norm AS (
        SELECT * REPLACE (
            regexp_replace(trim("KUNNR"), '^0+(.)', '\1') AS "KUNNR"
        ) FROM step_kna1_gate
    ),

    step_kna1_dedup AS (
        SELECT DISTINCT ON ("KUNNR") * FROM step_kna1_norm
    )

SELECT * FROM step_kna1_dedup
