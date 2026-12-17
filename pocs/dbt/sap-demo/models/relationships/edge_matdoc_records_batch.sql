{{ config(meta=hash_graph.link('records', [
    hash_graph.left('material-document', '_sap_id', ['MATDOC.BUDAT', 'MATDOC.MBLNR', 'MATDOC.MJAHR', 'MATDOC.SHKZG', 'MATDOC.ZEILE'], 'Construct composite ID'),
    hash_graph.right('batch', '_target_id', 'MCHA.CHARG', 'SQL expression'),
])) }}

WITH
    src AS (SELECT * FROM {{ ref('cp_matdoc') }}),

    target AS (SELECT * FROM {{ ref('cp_batch') }}),

    step_matdoc_records_batch_filter AS (
        SELECT
            src._sap_id,
            target."_sap_id" AS _target_id
        FROM src
        INNER JOIN target ON trim(src."CHARG") = target."_sap_id"
        WHERE trim(src."CHARG") != ''
    )

SELECT * FROM step_matdoc_records_batch_filter
