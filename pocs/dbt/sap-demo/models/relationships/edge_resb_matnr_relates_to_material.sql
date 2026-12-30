WITH
    src AS (SELECT * FROM {{ ref('cp_resb') }}),

    target AS (SELECT * FROM {{ ref('cp_makt') }}),

    step_resb_matnr_filter AS (
        SELECT src.* FROM src INNER JOIN target ON src."MATNR" = target."MATNR"
    )

SELECT * FROM step_resb_matnr_filter
