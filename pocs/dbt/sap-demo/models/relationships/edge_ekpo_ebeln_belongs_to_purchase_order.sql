WITH
    src AS (SELECT * FROM {{ ref('cp_ekpo') }}),

    target AS (SELECT * FROM {{ ref('cp_ekko') }}),

    step_ekpo_ebeln_filter AS (
        SELECT src.* FROM src INNER JOIN target ON src."EBELN" = target."EBELN"
    )

SELECT * FROM step_ekpo_ebeln_filter
