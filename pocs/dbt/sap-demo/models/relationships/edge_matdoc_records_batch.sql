WITH
    src AS (SELECT * FROM {{ ref('cp_matdoc') }}),

    target AS (SELECT * FROM {{ ref('cp_batch') }}),

    step_matdoc_records_batch_filter AS (
        SELECT
            src."MBLNR",
            src."MJAHR",
            src."BUDAT",
            src."ZEILE",
            src."SHKZG",
            target."MATNR",
            target."CHARG"
        FROM src
        INNER JOIN target ON src."MATNR" = target."MATNR" AND trim(src."CHARG") = target."CHARG"
        WHERE trim(src."CHARG") != ''
    )

SELECT * FROM step_matdoc_records_batch_filter
