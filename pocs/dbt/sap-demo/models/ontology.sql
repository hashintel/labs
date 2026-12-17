-- Include the pinned catalog in the dbt manifest for mapping consumers.
{% set catalog = hash_catalog() %}
{{ config(meta={'hash_catalog': catalog}) }}

SELECT
    value ->> 'kind' AS kind,
    value ->> '$."$id"' AS type_id,
    value AS schema
FROM json_each('{{ tojson(catalog.types if execute else []) | replace("'", "''") }}')
