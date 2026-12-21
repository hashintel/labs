WITH
    src AS (SELECT * FROM {{ ref('cp_lips') }}),

    target AS (SELECT * FROM {{ ref('cp_vbap') }}),

    step_lips_vgpos_filter AS (
        SELECT
            src."VBELN",
            src."POSNR",
            target."VBELN" AS "VGBEL",
            target."POSNR" AS "VGPOS"
        FROM src
        INNER JOIN target ON src."VGBEL" = target."VBELN" AND src."VGPOS" = target."POSNR"
    )

SELECT * FROM step_lips_vgpos_filter
