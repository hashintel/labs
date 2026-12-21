WITH
    src AS (SELECT * FROM {{ ref('cp_vbap') }}),

    target AS (SELECT * FROM {{ ref('cp_vbak') }}),

    step_vbap_vbeln_filter AS (
        SELECT src.* FROM src INNER JOIN target ON src."VBELN" = target."VBELN"
    )

SELECT * FROM step_vbap_vbeln_filter
