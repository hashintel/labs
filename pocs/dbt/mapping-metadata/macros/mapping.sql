{# These macros return plain metadata for config(meta=...). No database calls. #}
{% macro type_url(kind, name) %}
    {% if name.startswith('https://') %}{{ return(name) }}{% endif %}
    {% set standard = kind == 'data' and name in ['text', 'number'] %}
    {% set base = 'https://blockprotocol.org/@blockprotocol' if standard else 'https://hash.ai/@h' %}
    {{ return(base ~ '/types/' ~ kind ~ '-type/' ~ name ~ '/v/1') }}
{% endmacro %}

{% macro mapping(kind, name, rules) %}
    {% set url = hash_graph.type_url('entity', name) %}
    {% set keys = ['identity'] if kind == 'entity' else ['left', 'right'] %}
    {% if rules | length < keys | length %}
        {{ exceptions.raise_compiler_error(model.name ~ ': missing mapping keys') }}
    {% endif %}
    {% for rule in rules %}
        {% set expected = keys[loop.index0] if loop.index0 < keys | length else 'property' %}
        {% if rule.role != expected %}
            {{ exceptions.raise_compiler_error(model.name ~ ': expected ' ~ expected) }}
        {% endif %}
        {% do rule.update(dict(model_id=model.name, kind=kind, entity_type=url)) %}
    {% endfor %}
    {{ return({'hash': dict(kind=kind, entity_type=url, rules=rules)}) }}
{% endmacro %}

{% macro entity(name, rules) %}
    {{ return(hash_graph.mapping('entity', name, rules)) }}
{% endmacro %}

{% macro link(name, rules) %}
    {{ return(hash_graph.mapping('link', name, rules)) }}
{% endmacro %}

{% macro field(role, column, sources, derivation, endpoint=none) %}
    {% set rule = dict(role=role, inputs=[column], derivation=derivation,
                       source_fields=[sources] if sources is string else sources,
                       transformation='direct', value_sql='r.' ~ adapter.quote(column) ~ '::varchar') %}
    {% if endpoint %}
        {% do rule.update(dict(endpoint_type=hash_graph.type_url('entity', endpoint))) %}
    {% endif %}
    {{ return(rule) }}
{% endmacro %}

{% macro identity(column, sources, derivation=none) %}
    {{ return(hash_graph.field('identity', column, sources, derivation)) }}
{% endmacro %}

{% macro left(entity, column, sources, derivation=none) %}
    {{ return(hash_graph.field('left', column, sources, derivation, entity)) }}
{% endmacro %}

{% macro right(entity, column, sources, derivation=none) %}
    {{ return(hash_graph.field('right', column, sources, derivation, entity)) }}
{% endmacro %}

{% macro property(name, column, sources, derivation=none, data_type=none, currency=none, quantity=none) %}
    {% if (currency and quantity) or (data_type and (currency or quantity)) %}
        {{ exceptions.raise_compiler_error(model.name ~ ': conflicting types for ' ~ column) }}
    {% endif %}
    {% set rule = hash_graph.field('property', column, sources, derivation) %}
    {% do rule.update(dict(property_type=hash_graph.type_url('property', name))) %}
    {% if currency or quantity %}
        {% do rule.inputs.append(currency or quantity) %}
        {% set unit = 'currency' if currency else 'quantity' %}
        {% set lookup %}
        coalesce(
            u.types['{{ unit }}:' || trim(r.{{ adapter.quote(rule.inputs[1]) }})],
            u.types['{{ unit }}:*'],
            error('Unmapped {{ unit }} for {{ model.name }}.{{ column }}')
        )
        {% endset %}
        {% do rule.update(dict(unit_map=unit, transformation='measure', data_type_sql=lookup | trim)) %}
    {% else %}
        {% set url = hash_graph.type_url('data', data_type or 'text') %}
        {% set conversions = {'date': 'date', 'calendar-year': 'year', 'number': 'number', 'percentage': 'number'} %}
        {% do rule.update(dict(data_type=url, data_type_sql="'" ~ url ~ "'",
                               transformation=conversions.get(data_type or 'text', 'direct'))) %}
    {% endif %}
    {% set casts = {'date': 'date', 'year': 'integer', 'number': 'decimal(30, 8)', 'measure': 'decimal(30, 8)'} %}
    {% set cast = casts.get(rule.transformation) %}
    {% set value = "nullif(trim(" ~ rule.value_sql ~ "), '')" %}
    {% do rule.update(dict(value_sql='cast(' ~ value ~ ' as ' ~ cast ~ ')' if cast else value)) %}
    {{ return(rule) }}
{% endmacro %}
