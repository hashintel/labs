WITH
    src AS (SELECT * FROM {{ ref('cp_resb') }}),

    target AS (SELECT * FROM {{ ref('cp_t001w') }}),

    step_resb_werks_filter AS (
        SELECT
            src."RSNUM",
            src."RSPOS",
            target."WERKS" AS _target_werks
        FROM src
        INNER JOIN target ON trim(src."WERKS") = target."WERKS"
    )

SELECT * FROM step_resb_werks_filter
