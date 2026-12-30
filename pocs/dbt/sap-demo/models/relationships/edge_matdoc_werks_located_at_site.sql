WITH
    src AS (SELECT * FROM {{ ref('cp_matdoc') }}),

    target AS (SELECT * FROM {{ ref('cp_t001w') }}),

    step_matdoc_werks_filter AS (
        SELECT
            src."MBLNR",
            src."MJAHR",
            src."BUDAT",
            src."ZEILE",
            src."SHKZG",
            target."WERKS" AS _target_werks
        FROM src
        INNER JOIN target ON trim(src."WERKS") = target."WERKS"
    )

SELECT * FROM step_matdoc_werks_filter
