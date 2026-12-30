WITH
    src AS (SELECT * FROM {{ ref('cp_afpo') }}),

    target AS (SELECT * FROM {{ ref('cp_t001w') }}),

    step_afpo_dwerk_filter AS (
        SELECT
            src."AUFNR",
            src."POSNR",
            target."WERKS" AS _target_werks
        FROM src
        INNER JOIN target ON trim(src."DWERK") = target."WERKS"
    )

SELECT * FROM step_afpo_dwerk_filter
