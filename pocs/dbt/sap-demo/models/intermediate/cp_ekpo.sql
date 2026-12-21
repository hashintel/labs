WITH
    ekko_ref AS (SELECT * FROM {{ ref('cp_ekko') }}),

    step_ekpo_gate AS (
        SELECT i.* FROM {{ ref('stg_ekpo') }} AS i
        WHERE regexp_replace(trim(i."EBELN"), '^0+(.)', '\1') IN (
                SELECT "EBELN" FROM ekko_ref
            )
    ),

    step_ekpo_norm AS (
        SELECT * REPLACE (
            regexp_replace(trim("EBELN"), '^0+(.)', '\1') AS "EBELN",
            regexp_replace(trim("EBELP"), '^0+(.)', '\1') AS "EBELP",
            regexp_replace(trim("MATNR"), '^0+(.)', '\1') AS "MATNR"
        ) FROM step_ekpo_gate
    ),

    step_ekpo_dedup AS (
        SELECT DISTINCT ON ("EBELN", "EBELP") *
        FROM step_ekpo_norm
    )

SELECT * FROM step_ekpo_dedup
