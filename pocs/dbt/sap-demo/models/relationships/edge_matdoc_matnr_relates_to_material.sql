WITH
    src AS (SELECT * FROM {{ ref('cp_matdoc') }}),

    target AS (SELECT * FROM {{ ref('cp_makt') }}),

    step_matdoc_matnr_filter AS (
        SELECT src.* FROM src INNER JOIN target ON src."MATNR" = target."MATNR"
    )

SELECT * FROM step_matdoc_matnr_filter
