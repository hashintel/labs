WITH
    likp_ref AS (SELECT * FROM {{ ref('cp_likp') }}),

    step_vttp_gate AS (
        SELECT i.*
        FROM {{ ref('stg_vttp') }} AS i
        WHERE regexp_replace(trim(i."VBELN"), '^0+(.)', '\1') IN (SELECT "VBELN" FROM likp_ref)
    ),

    step_vttp_dedup AS (
        SELECT DISTINCT ON ("TKNUM", "TPNUM") *
        FROM step_vttp_gate
    )

SELECT * FROM step_vttp_dedup
