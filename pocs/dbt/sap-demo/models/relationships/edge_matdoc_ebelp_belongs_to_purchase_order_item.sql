WITH
    src AS (SELECT * FROM {{ ref('cp_matdoc') }}),

    target AS (SELECT * FROM {{ ref('cp_ekpo') }}),

    step_matdoc_ebelp_filter AS (
        SELECT
            src."MBLNR",
            src."MJAHR",
            src."BUDAT",
            src."ZEILE",
            src."SHKZG",
            target."EBELN",
            target."EBELP"
        FROM src
        INNER JOIN target ON src."EBELN" = target."EBELN" AND src."EBELP" = target."EBELP"
    )

SELECT * FROM step_matdoc_ebelp_filter
