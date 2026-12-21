WITH
    makt_ref AS (SELECT * FROM {{ ref('cp_makt') }}),

    step_mbew_gate AS (
        SELECT i.* FROM {{ ref('stg_mbew') }} AS i
        WHERE regexp_replace(trim(i."MATNR"), '^0+(.)', '\1') IN (
                SELECT "MATNR" FROM makt_ref
            )
    ),

    step_mbew_norm AS (
        SELECT * REPLACE (
            regexp_replace(trim("MATNR"), '^0+(.)', '\1') AS "MATNR",
            trim("BWKEY") AS "BWKEY", trim("BWTAR") AS "BWTAR"
        ) FROM step_mbew_gate
    ),

    step_mbew_currency AS (
        SELECT
            i.*,
            'CHF' AS "_currency"
        FROM step_mbew_norm AS i
    ),

    step_mbew_dedup AS (
        SELECT DISTINCT ON ("MATNR", "BWKEY", "BWTAR") *
        FROM step_mbew_currency
    )

SELECT * FROM step_mbew_dedup
