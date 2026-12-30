WITH
    src AS (SELECT * FROM {{ ref('cp_stpo') }}),

    target AS (SELECT * FROM {{ ref('cp_makt') }}),

    step_stpo_idnrk_filter AS (
        SELECT src.* FROM src INNER JOIN target ON src."IDNRK" = target."MATNR"
    )

SELECT * FROM step_stpo_idnrk_filter
