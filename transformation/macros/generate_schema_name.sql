{#- dbt-duckdb ships no schema macro of its own, so dbt's built-in would build `<target schema>_<custom>`
    (`primary_staging`). Both platforms on this engine give each Intent its own container, a database copy or a
    database clone, so there is no prefix: this macro only stops the join, and an unconfigured node lands in the
    target schema while a configured one lands in its named schema, on every target. -#}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
