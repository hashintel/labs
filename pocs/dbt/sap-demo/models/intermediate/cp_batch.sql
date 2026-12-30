-- Batch numbers repeat across materials. Sites belong on the Stored At link.
SELECT DISTINCT
    "MATNR",
    "CHARG"
FROM {{ ref('cp_batch_pairs') }}
