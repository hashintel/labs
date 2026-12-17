{% macro hash_catalog() %}
    {{ return({'types': sap_ontology(), 'units': sap_units()}) }}
{% endmacro %}
