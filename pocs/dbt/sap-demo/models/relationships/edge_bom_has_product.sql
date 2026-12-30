WITH
    src AS (SELECT * FROM {{ ref('cp_mast') }}),

    bom AS (SELECT * FROM {{ ref('cp_stko') }}),

    target AS (SELECT * FROM {{ ref('cp_makt') }}),

    step_bom_has_product_join AS (
        SELECT
            bom."STLNR",
            bom."STLAL",
            src."MATNR"
        FROM src
        INNER JOIN bom ON src."STLNR" = bom."STLNR" AND src."STLAL" = bom."STLAL"
        INNER JOIN target ON src."MATNR" = target."MATNR"
    )

SELECT * FROM step_bom_has_product_join
