WITH
    step_marc_norm AS (
        SELECT * REPLACE (
            regexp_replace(trim("MATNR"), '^0+(.)', '\1') AS "MATNR"
        ) FROM {{ ref('stg_marc') }}
    ),

    step_marc_dedup AS (
        SELECT DISTINCT ON ("MATNR", "WERKS") *
        FROM step_marc_norm
    )

SELECT * FROM step_marc_dedup
