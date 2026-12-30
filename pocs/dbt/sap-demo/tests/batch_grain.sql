SELECT DISTINCT
    matnr,
    charg
FROM {{ ref('cp_batch_pairs') }}
ANTI JOIN {{ ref('cp_batch') }} USING (matnr, charg)

UNION ALL

SELECT
    matnr,
    charg
FROM {{ ref('cp_batch_stock') }}
ANTI JOIN {{ ref('cp_batch_pairs') }} USING (matnr, charg)
