# dbt demos

Start with [one team, one property](minimal/README.md) to see how SQL and YAML become gold tables. For larger examples, see [SAP](sap-demo/README.md) and [TPC-H](tpch-demo/README.md).

## Validate HASH mappings

After `dbt deps`, run `dbt build` in the demo with its profile configured. The shared `hash_projection` package checks the mapping declarations and compares them with `gold.mappings`, including rules for empty models. To validate metadata without building tables, run `dbt check --select package:hash_projection` and `dbt run-operation hash_projection.validate_mappings`.

## Format and lint SQL

Run from `pocs/dbt` (no dbt installation, credentials or warehouse required):

```sh
uvx --python 3.12 sqlfluff@4.5.0 format .
uvx --python 3.12 sqlfluff@4.5.0 lint --warn-unused-ignores .
```

Use `fix` instead of `format` for additional automatic fixes. Review changes and run dbt tests before committing. CI checks both demos without rewriting files.

[`.sqlfluff`](.sqlfluff) follows HASH's DuckDB conventions. SQLFluff renders SQL with dbt Jinja built-ins. Model and column mappings use native `config.meta.hash` in adjacent YAML files, not SQL macros. SQLFluff does not validate mapping semantics. Generated artifacts, installed packages and the macro-only output and projection wrappers are excluded. The HASH repository lints the package SQL and `dbt build` executes the wrappers.
