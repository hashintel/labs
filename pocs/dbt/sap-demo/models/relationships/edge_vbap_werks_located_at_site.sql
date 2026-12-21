WITH
    src AS (SELECT * FROM {{ ref('cp_vbap') }}),

    target AS (SELECT * FROM {{ ref('cp_t001w') }}),

    step_vbap_werks_filter AS (
        SELECT
            src."VBELN",
            src."POSNR",
            target."WERKS" AS _target_werks
        FROM src
        INNER JOIN target ON trim(src."WERKS") = target."WERKS"
    )

SELECT * FROM step_vbap_werks_filter
