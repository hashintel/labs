WITH
    src AS (SELECT * FROM {{ ref('cp_batch_stock') }}),

    target AS (SELECT * FROM {{ ref('cp_t001w') }}),

    step_mcha_stored_at_filter AS (
        SELECT
            src."CHARG" AS _src_charg,
            target."WERKS" AS _target_werks,
            sum(src."CLABS") AS "CLABS",
            sum(src."CINSM") AS "CINSM",
            sum(src."CEINM") AS "CEINM",
            sum(src."CSPEM") AS "CSPEM",
            any_value(src."MEINS") AS "MEINS"
        FROM src INNER JOIN target ON trim(src."WERKS") = target."WERKS"
        GROUP BY src."CHARG", target."WERKS"
    )

SELECT * FROM step_mcha_stored_at_filter
