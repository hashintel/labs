-- cp_batch_pairs already restricts the batches to those referenced by movements or deliveries.
SELECT DISTINCT ON ("CHARG") *
FROM {{ ref('cp_batch_pairs') }}
