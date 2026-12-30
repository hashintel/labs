# SAP dbt demo

This project reads 23 `bronze` tables from DuckLake, transforms them in `silver` and builds [three output models](models/outputs): `gold.entities`, `gold.links` and `gold.mappings`. Native dbt YAML describes 21 entity models and 36 link models. `dbt deps` installs the reusable HASH projection macros and checks [pinned here](packages.yml). No sibling checkout, Graph connection or credentials are required.

## Build and test

From the Labs root with uv, dbt OSS 2.0.15 and the DuckDB 2.0.1 driver:

```sh
cd pocs/dbt/sap-demo
export DBT_PROFILES_DIR="$PWD/.."
export SAP_CATALOG="$PWD/sap.ducklake"
uv run --frozen --python 3.12 --project ../../../libs/sap-mock-data \
  sap-mock generate "$SAP_CATALOG" --seed 42 --scale-factor 0.1 --scenarios demo
dbt deps
dbt build
```

Skip generation to reuse the same bronze snapshot. CI runs these steps on changes to the generator or dbt project and publishes `manifest.json` as a directly downloadable artifact on the workflow run.

## Add a mapping

Add a SQL model and declare `config.meta.hash` in its YAML. Add its model name to [projected_entities.sql](models/projection/projected_entities.sql) or [projected_links.sql](models/projection/projected_links.sql). The shared macro calls `ref()` on each input. The two silver snapshots support incremental updates and deletions. The three output models use those same dependencies, so `mappings` needs no separate list. `dbt build` checks output configurations, physical schemas, identities and endpoints.

## Run as an external HASH integration

The same project can be mounted read-only by the two Compose jobs in `apps/hash-integrations/compose.yaml` in HASH. No copy of the models or generated files is needed there. Follow that app's README to configure the development MinIO bucket, storage credentials and disposable Graph. Set `HASH_DBT_PROJECT` to the absolute path of this directory, `HASH_DBT_WORKSPACE` to a new absolute workspace and `HASH_INSTANCE=sap-mock`.

Generate once from the Labs root:

```bash
mkdir -p "$HASH_DBT_WORKSPACE"
test ! -e "$HASH_DBT_WORKSPACE/graph.ducklake" || exit 1
uv run --frozen --python 3.12 --project libs/sap-mock-data sap-mock generate \
  "$HASH_DBT_WORKSPACE/graph.ducklake" --seed 42 --scale-factor 0.1 --scenarios demo \
  --data-path "s3://hash-integrations/$(openssl rand -hex 16)/" --s3-endpoint http://127.0.0.1:9000
```

Run `transform`, then `sink` as documented in HASH. The runner uses its own profile and bundled package to build and validate the same project-owned outputs before publication. Read the manifest at `$HASH_DBT_WORKSPACE/target/manifest.json`. Before delivery, run HASH API's system ontology migrations and verify that the exact versions referenced by the project are active and visible to the sender. The sender checks references but cannot install types or substitute newer versions.

## Read the mappings

Use `target/manifest.json` from a successful build. This is the native dbt manifest, including SQL and macro sources. Review it before sharing.

```js
const outputs = Object.values(manifest.nodes).filter(
  (node) =>
    node.resource_type === "model" &&
    node.package_name === manifest.metadata.project_name &&
    node.meta.hash,
);
const mappings = outputs.map((node) => ({
  id: node.unique_id,
  ...node.meta.hash,
  properties: Object.values(node.columns)
    .filter((column) => column.meta?.hash)
    .map((column) => ({ column: column.name, ...column.meta.hash })),
}));
```

Declare entity, link, endpoint, property and data types with full versioned HTTPS URLs. Properties require `data_type` even for text, unless `currency` or `quantity` selects the data type from the unit catalog. The YAML column name is the transformed output column, not necessarily the property slug.

Group by `node.unique_id`, not the type URL. `node.meta.hash` contains `kind` and `entity_type`. An entity declares an ordered `identity` array; a [link](models/relationships/edge_vbap_werks_located_at_site.yml) declares `left` and `right`, each with `entity_type` and `identity`. Properties live under `column.meta.hash`. Resolve titles through Graph using the versioned URLs. The standalone manifest contains references, not schemas.

Use `depends_on.nodes` to follow upstream models and `compiled_code` to inspect the SQL. [Sales Order](models/intermediate/cp_vbak.yml) declares `identity: [sales-order-number]` separately from the property on that column. The project's `mappings` model generates executable rules in `gold.mappings`; the frontend reads declarations from the manifest.

For composite keys, pass the ordered output columns directly: [Sales Order Item](models/intermediate/cp_vbap.yml) uses `identity: [VBELN, POSNR]`. Link endpoints use the same component order, even when the column names differ. The projection escapes `%` and `:` within components and joins them with `::`. Null components fail the build; empty strings retain their position. Single keys stay unchanged. Changing key order or encoding changes existing entity IDs.

Batches use `[MATNR, CHARG]` because materials can share a batch number. Stock is scoped to the material, batch and site. This replaces the previous `CHARG`-only IDs: inspect stale batches and links before opting into `--archive-missing` on an existing Graph destination.

For `net-value`, the mapping uses the amount and the `currency-code` input to produce a typed value.

### Examples

- **Join:** [stg_makt](models/staging/stg_makt.sql) joins `MAKT` to `MARA` by material number. [Material](models/intermediate/cp_makt.sql) takes its name from `MAKT.MAKTX` and type from `MARA.MTART`.
- **Split:** `AFKO` feeds [Production Order](models/intermediate/cp_afko.sql) and [Production Order Item](models/intermediate/cp_afpo.sql). The mock [derives item `0001`](models/staging/stg_afpo.sql) from the header.
- **Foreign key:** [Has Customer](models/relationships/edge_vbak_kunnr_relates_to_customer.sql) connects Sales Order (`VBAK.VBELN`) to Customer (`VBAK.KUNNR` matching `KNA1.KUNNR`).
- **Link properties:** [stg_mchb](models/staging/stg_mchb.sql) aggregates `MCHA` stock using `MARA.MEINS`. [Stored At](models/relationships/edge_mcha_stored_at.sql) puts four quantities on the Batch → Site relationship.

The [original mapping](https://github.com/hashintel/labs/blob/04b29a23a7e69d244eda948c0561bf01599d081a/pocs/integrations/examples/sap-mock/sap-mock.yaml) has 131 property rules (224 rules including IDs and endpoints). Keep mapped models with zero rows: the mock lacks `LIPS.CHARG` and `MATDOC.EBELN/EBELP`. [hash_units](macros/catalog/units.sql) translates SAP unit and currency codes to data type URLs. HASH API's [TypeScript migrations](https://github.com/hashintel/hash/tree/main/apps/hash-api/src/graph/ensure-system-graph-is-initialized/migrate-ontology-types/migrations) own the system ontology.
