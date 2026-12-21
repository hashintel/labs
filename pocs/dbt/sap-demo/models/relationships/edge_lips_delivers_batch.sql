WITH
    src AS (SELECT * FROM {{ ref('cp_lips') }}),

    target AS (SELECT * FROM {{ ref('cp_batch') }}),

    step_lips_delivers_batch_filter AS (
        SELECT
            src."VBELN",
            src."POSNR",
            target."MATNR",
            target."CHARG"
        FROM src
        INNER JOIN target ON src."MATNR" = target."MATNR" AND trim(src."CHARG") = target."CHARG"
        WHERE trim(src."CHARG") != ''
    )

SELECT * FROM step_lips_delivers_batch_filter
