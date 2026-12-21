WITH
    src AS (SELECT * FROM {{ ref('cp_matdoc') }}),

    target AS (SELECT * FROM {{ ref('cp_batch') }}),

    prod AS (SELECT * FROM {{ ref('cp_afko') }}),

    step_afko_yields_batch_filter AS (
        SELECT DISTINCT
            src."AUFNR",
            target."MATNR",
            target."CHARG"
        FROM src
        INNER JOIN target ON src."MATNR" = target."MATNR" AND trim(src."CHARG") = target."CHARG"
        INNER JOIN prod ON src."AUFNR" = prod."AUFNR"
        WHERE trim(src."BWART") = '101' AND trim(src."AUFNR") != '' AND trim(src."CHARG") != ''
    )

SELECT * FROM step_afko_yields_batch_filter
