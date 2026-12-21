-- Every material with a usable English translation should expose that translation.
SELECT material.matnr
FROM {{ ref('cp_makt') }} AS material
WHERE EXISTS (
        SELECT 1 FROM {{ ref('stg_makt') }} AS translation
        WHERE translation.matnr = material.matnr
            AND upper(trim(translation.spras)) IN ('E', 'EN')
            AND nullif(trim(translation.maktx), '') IS NOT NULL
    )
    AND (material.language_name IS DISTINCT FROM 'English' OR nullif(trim(material.maktx), '') IS NULL)
