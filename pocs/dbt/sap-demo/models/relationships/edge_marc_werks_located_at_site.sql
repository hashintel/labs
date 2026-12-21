WITH
    src AS (SELECT * FROM {{ ref('cp_marc') }}),

    target AS (SELECT * FROM {{ ref('cp_t001w') }}),

    step_marc_werks_filter AS (
        SELECT
            src."MATNR",
            src."WERKS",
            target."WERKS" AS _target_werks
        FROM src
        INNER JOIN target ON trim(src."WERKS") = target."WERKS"
    )

SELECT * FROM step_marc_werks_filter
