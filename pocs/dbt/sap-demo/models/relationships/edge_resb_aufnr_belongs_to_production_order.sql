WITH
    src AS (SELECT * FROM {{ ref('cp_resb') }}),

    target AS (SELECT * FROM {{ ref('cp_afko') }}),

    step_resb_aufnr_filter AS (
        SELECT src.* FROM src INNER JOIN target ON src."AUFNR" = target."AUFNR"
    )

SELECT * FROM step_resb_aufnr_filter
