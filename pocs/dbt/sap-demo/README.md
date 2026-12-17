# SAP mappings for HASH

This is a dbt project, not a runner. It reads 23 `bronze` tables and defines 21 entity and 36 directed link mappings. The Labs generator writes bronze directly into DuckLake. HASH supplies the `hash_graph` package, build runner, graph tests and Graph sender. No credentials, profiles, delivery code or generated artifacts belong here.

## Run from HASH

With sibling checkouts, run from the HASH root. Follow `libs/@local/integrations/dbt/README.md` in HASH for the pinned tools. Use a fresh workspace for local files; no object store or credentials are needed.

```sh
project=../labs/pocs/dbt/sap-demo
runner=./libs/@local/integrations/dbt/run.sh
workspace=$PWD/var/integrations/sap-mock
"$runner" "$project" --check

# Skip generation to reuse an existing bronze snapshot.
uv run --frozen --python 3.12 --project ../labs/libs/sap-mock-data \
  sap-mock generate "$workspace/graph.ducklake" --seed 42 --scale-factor 0.1 --scenarios demo
"$runner" "$project" "$workspace"
```

Use `sap-mock` as the instance for `hash-integrations deliver` with this workspace's `graph.ducklake` and `published.json`. Delivery is separate from dbt. Some dates are relative to the day of generation; reuse the same DuckLake snapshot for exact comparisons.

## CI

From the Labs root, run `pocs/dbt/ci.sh` to generate a disposable catalog and build and test staging with dbt OSS 2.0.15 and the DuckDB 2.0.1 driver. Run `pocs/dbt/ci.sh ../hash` for the full build, including graph integrity and sales-order parity. Set `MANIFEST_OUTPUT` to save the tested graph manifest outside the temporary workspace.

The GitHub workflow runs the generator tests and staging build on changes to either project. Set the repository variable `HASH_DBT_REF` to a published `hashintel/hash` commit containing `libs/@local/integrations/dbt/run.sh` and `hash_graph` to run the full build instead and upload `sap-mappings`. Without this revision, CI tests staging only and does not publish a partial manifest.

## Read the graph

Use `$workspace/target/manifest.json` from a successful build. This is the native dbt manifest, including SQL and macro sources. Review it before sharing.

```js
const outputs = Object.values(manifest.nodes).filter(
  (node) =>
    node.resource_type === "model" &&
    node.package_name === manifest.metadata.project_name &&
    node.meta.hash,
);
const { types, units } =
  manifest.nodes["model.hash_graph.ontology"].meta.hash_catalog;
const byId = new Map(types.map((type) => [type.$id, type]));
```

Group by `node.unique_id`, not the type URL. `node.meta.hash` contains `kind`, `entity_type` and ordered `rules`. An entity starts with an `identity` rule; a link starts with `left` and `right` rules with versioned `endpoint_type` URLs. The remaining rules are properties. Resolve titles with `byId.get(url).title`.

`source_fields` lists declared `TABLE.COLUMN` origins. `inputs` are columns of the transformed model. `derivation` explains upstream changes; `value_sql` and `data_type_sql` are the final projection expressions. For example, [Sales Order](models/intermediate/cp_vbak.sql) uses `VBAK.NETWR` for net value and `VBAK.WAERK` to select the currency data type from `units`. Source fields are checked for existence and table reachability, not inferred from arbitrary SQL. Follow `depends_on.nodes` through `manifest.nodes` and `manifest.sources` to inspect joins and compiled SQL.

### Examples

- **Join:** [stg_makt](models/staging/stg_makt.sql) joins `MAKT` to `MARA` by material number. [Material](models/intermediate/cp_makt.sql) takes its name from `MAKT.MAKTX` and type from `MARA.MTART`.
- **Split:** `AFKO` feeds [Production Order](models/intermediate/cp_afko.sql) and [Production Order Item](models/intermediate/cp_afpo.sql). The mock [derives item `0001`](models/staging/stg_afpo.sql) from the header.
- **Foreign key:** [Has Customer](models/relationships/edge_vbak_kunnr_relates_to_customer.sql) connects Sales Order (`VBAK.VBELN`) to Customer (`VBAK.KUNNR` matching `KNA1.KUNNR`).
- **Link properties:** [stg_mchb](models/staging/stg_mchb.sql) aggregates `MCHA` stock using `MARA.MEINS`. [Stored At](models/relationships/edge_mcha_stored_at.sql) puts four quantities on the Batch → Site relationship.

The [original mapping](https://github.com/hashintel/labs/blob/04b29a23a7e69d244eda948c0561bf01599d081a/pocs/integrations/examples/sap-mock/sap-mock.yaml) has 131 property rules (224 rules including IDs and endpoints). Keep mapped models with zero rows: the mock lacks `LIPS.CHARG` and `MATDOC.EBELN/EBELP`. Register mapped models in [export_models](macros/export_models.sql). [hash_catalog](macros/hash_catalog.sql) supplies [units](macros/catalog/units.sql) and the [ontology](macros/catalog/ontology.sql) pinned from HASH `f369929a715f7445ba2f3754991101a70bb218c5:infra/seeded-demo/data/graph-data.sql.gz`.
