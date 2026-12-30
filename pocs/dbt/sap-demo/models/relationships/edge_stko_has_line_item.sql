WITH
    bom AS (SELECT * FROM {{ ref('cp_stko') }}),

    item AS (SELECT * FROM {{ ref('cp_stpo') }}),

    step_stko_has_line_item_join AS (
        SELECT
            bom."STLNR",
            bom."STLAL",
            item."STLTY",
            item."STLKN"
        FROM bom
        INNER JOIN item ON bom."STLTY" = item."STLTY" AND bom."STLNR" = item."STLNR"
    )

SELECT * FROM step_stko_has_line_item_join
