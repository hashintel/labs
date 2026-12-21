WITH
    src AS (SELECT * FROM {{ ref('cp_marc') }}),

    target AS (SELECT * FROM {{ ref('cp_makt') }}),

    step_marc_matnr_filter AS (
        SELECT src.* FROM src INNER JOIN target ON src."MATNR" = target."MATNR"
    )

SELECT * FROM step_marc_matnr_filter
