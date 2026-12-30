WITH
    matdoc_ref AS (SELECT * FROM {{ ref('cp_matdoc') }}),

    ekpo_ref AS (SELECT * FROM {{ ref('cp_ekpo') }}),

    afpo_ref AS (SELECT * FROM {{ ref('cp_afpo') }}),

    lips_ref AS (SELECT * FROM {{ ref('cp_lips') }}),

    resb_ref AS (SELECT * FROM {{ ref('cp_resb') }}),

    step_t001w_gate AS (
        SELECT i.* FROM {{ ref('stg_t001w') }} AS i
        WHERE trim(i."WERKS") IN (
                SELECT trim("WERKS") FROM matdoc_ref
                UNION
                SELECT trim("WERKS") FROM ekpo_ref
                UNION
                SELECT trim("DWERK") FROM afpo_ref
                UNION
                SELECT trim("WERKS") FROM lips_ref
                UNION
                SELECT trim("WERKS") FROM resb_ref
            )
    ),

    step_t001w_dedup AS (
        SELECT DISTINCT ON ("WERKS") * FROM step_t001w_gate
    )

SELECT * FROM step_t001w_dedup
