SELECT stock.*
FROM {{ ref('stg_mchb') }} AS stock
SEMI JOIN {{ ref('cp_batch') }} USING (matnr, charg)
SEMI JOIN {{ ref('cp_t001w') }} USING (werks)
