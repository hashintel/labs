{{ config(meta=hash_graph.entity('batch', [
    hash_graph.identity('_sap_id', 'MCHA.CHARG', 'SQL expression'),
    hash_graph.property('batch-number', 'CHARG', 'MCHA.CHARG', 'SQL expression'),
])) }}

-- cp_batch_pairs already restricts the batches to those referenced by movements or deliveries.
SELECT DISTINCT ON ("CHARG")
    "CHARG"::VARCHAR AS "_sap_id",
    *
FROM {{ ref('cp_batch_pairs') }}
