WITH
    src AS (SELECT * FROM {{ ref('cp_vttp') }}),

    target AS (SELECT * FROM {{ ref('cp_likp') }}),

    step_vttp_vbeln_filter AS (
        SELECT
            src."TKNUM",
            src."TPNUM",
            target."VBELN" AS _target_vbeln
        FROM src INNER JOIN target ON src."VBELN" = target."VBELN"
    )

SELECT * FROM step_vttp_vbeln_filter
