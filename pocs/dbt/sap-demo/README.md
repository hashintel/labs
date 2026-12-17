# SAP dbt demo

This standalone dbt project reads 23 `bronze` tables from DuckLake and builds the models in `silver`. The [local macro package](../mapping-metadata) describes 21 entity and 36 link mappings in dbt metadata. No other checkout, credentials or service is required.

## Build and test

From the Labs root with uv, dbt OSS 2.0.15 and the DuckDB 2.0.1 driver:

```sh
cd pocs/dbt/sap-demo
export DBT_PROFILES_DIR="$PWD/.."
export SAP_CATALOG="$PWD/sap.ducklake"
uv run --frozen --python 3.12 --project ../../../libs/sap-mock-data \
  sap-mock generate "$SAP_CATALOG" --seed 42 --scale-factor 0.1 --scenarios demo
dbt deps
dbt build --select package:sap_graph
```

Skip generation to reuse the same bronze snapshot. CI runs these steps on changes to the generator or dbt project and publishes `manifest.json` as a directly downloadable artifact on the workflow run.

## Read the mappings

Use `target/manifest.json` from a successful build. This is the native dbt manifest, including SQL and macro sources. Review it before sharing.

```js
const outputs = Object.values(manifest.nodes).filter(
  (node) =>
    node.resource_type === "model" &&
    node.package_name === manifest.metadata.project_name &&
    node.meta.hash,
);
const { types, units } =
  manifest.nodes["model.sap_graph.ontology"].meta.hash_catalog;
const byId = new Map(types.map((type) => [type.$id, type]));
```

Group by `node.unique_id`, not the type URL. `node.meta.hash` contains `kind`, `entity_type` and ordered `rules`. An entity starts with an `identity` rule; a link starts with `left` and `right` rules with versioned `endpoint_type` URLs. The remaining rules are properties. Resolve titles with `byId.get(url).title`.

`source_fields` lists declared `TABLE.COLUMN` origins. `inputs` are columns of the transformed model. `derivation` explains upstream changes; `value_sql` and `data_type_sql` are the final projection expressions. For example, [Sales Order](models/intermediate/cp_vbak.sql) uses `VBAK.NETWR` for net value and `VBAK.WAERK` to select the currency data type from `units`. Source fields are declared metadata, not inferred from arbitrary SQL. Follow `depends_on.nodes` through `manifest.nodes` and `manifest.sources` to inspect joins and compiled SQL.

### Examples

- **Join:** [stg_makt](models/staging/stg_makt.sql) joins `MAKT` to `MARA` by material number. [Material](models/intermediate/cp_makt.sql) takes its name from `MAKT.MAKTX` and type from `MARA.MTART`.
- **Split:** `AFKO` feeds [Production Order](models/intermediate/cp_afko.sql) and [Production Order Item](models/intermediate/cp_afpo.sql). The mock [derives item `0001`](models/staging/stg_afpo.sql) from the header.
- **Foreign key:** [Has Customer](models/relationships/edge_vbak_kunnr_relates_to_customer.sql) connects Sales Order (`VBAK.VBELN`) to Customer (`VBAK.KUNNR` matching `KNA1.KUNNR`).
- **Link properties:** [stg_mchb](models/staging/stg_mchb.sql) aggregates `MCHA` stock using `MARA.MEINS`. [Stored At](models/relationships/edge_mcha_stored_at.sql) puts four quantities on the Batch → Site relationship.

The [original mapping](https://github.com/hashintel/labs/blob/04b29a23a7e69d244eda948c0561bf01599d081a/pocs/integrations/examples/sap-mock/sap-mock.yaml) has 131 property rules (224 rules including IDs and endpoints). Keep mapped models with zero rows: the mock lacks `LIPS.CHARG` and `MATDOC.EBELN/EBELP`. [hash_catalog](macros/hash_catalog.sql) supplies [units](macros/catalog/units.sql) and the [ontology](macros/catalog/ontology.sql) pinned from HASH `f369929a715f7445ba2f3754991101a70bb218c5:infra/seeded-demo/data/graph-data.sql.gz`.
