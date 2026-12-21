-- Stock is already aggregated by material, batch and site in stg_mchb.
SELECT
    matnr,
    charg,
    werks,
    clabs,
    cinsm,
    ceinm,
    cspem,
    meins
FROM {{ ref('cp_batch_stock') }}
