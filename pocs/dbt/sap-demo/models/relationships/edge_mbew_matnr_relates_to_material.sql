WITH
    src AS (SELECT * FROM {{ ref('cp_mbew') }}),

    target AS (SELECT * FROM {{ ref('cp_makt') }}),

    step_mbew_matnr_filter AS (
        SELECT src.* FROM src INNER JOIN target ON src."MATNR" = target."MATNR"
    )

SELECT * FROM step_mbew_matnr_filter
