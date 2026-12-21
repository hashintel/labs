-- Compare both price annotations with the source currency, not the projection rules.
SELECT
    v.matnr,
    v.bwkey,
    v.waers,
    p.key
FROM {{ ref('cp_mbew') }} AS v
INNER JOIN {{ ref('entities') }} AS e
    ON e.entity_type = 'https://hash.ai/@h/types/entity-type/material-valuation/v/1'
    AND e.source_id = concat_ws('::', v.matnr, v.bwkey, v.bwtar)
CROSS JOIN json_each(e.properties, '$.value') AS p
WHERE p.key IN (
        'https://hash.ai/@h/types/property-type/standard-price/',
        'https://hash.ai/@h/types/property-type/moving-average-price/'
    )
    AND (p.value -> 'metadata' ->> 'dataTypeId') IS DISTINCT FROM
    'https://hash.ai/@h/types/data-type/' || lower(v.waers) || '/v/1'
