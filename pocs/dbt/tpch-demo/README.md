# TPC-H → HASH Graph

This external project declares model and column mappings in native dbt YAML. It owns [three gold models](models/outputs) and lists their upstream models in [two silver projections](models/projection). The shared `hash_projection` package supplies SQL macros and checks. It projects selected business fields from **all eight** TPC-H tables. It is a sync fixture, not a benchmark or a lossless replica.

## Standalone build

From this directory with dbt-oss 2.0.15 and DuckDB 2.0.1, generate the fixture once in a new catalog and run the complete build:

```bash
export DBT_PROFILES_DIR="$PWD/.."
export HASH_DBT_CATALOG="$PWD/graph.ducklake"
test ! -e "$HASH_DBT_CATALOG" || exit 1
duckdb -no-agent -bail -cmd "attach 'ducklake:$HASH_DBT_CATALOG' as lake" < fixture.sql
dbt deps
dbt build
```

Subsequent builds need only `dbt build`. No Graph or MinIO is required.

## Run with the HASH publisher

1. Follow `apps/hash-integrations/README.md` in HASH to start development MinIO and set `DBT_ENV_SECRET_S3_KEY` and `DBT_ENV_SECRET_S3_SECRET`. Use an empty workspace per instance. From the HASH root set `HASH_DBT_PROJECT` to the absolute path of this directory and `HASH_DBT_WORKSPACE` to the absolute workspace path. Use `HASH_INSTANCE=tpch`.
2. Generate the initial snapshot once with DuckDB CLI 2.0.1. `dbgen` runs in memory; the eight persisted bronze tables use a new MinIO prefix.

```bash
mkdir -p "$HASH_DBT_WORKSPACE"
test ! -e "$HASH_DBT_WORKSPACE/graph.ducklake" || exit 1
export HASH_INSTANCE=tpch
export CATALOG="$HASH_DBT_WORKSPACE/graph.ducklake"
duckdb -no-agent -no-init -bail -cmd "$(<apps/hash-integrations/minio.sql)" \
  -cmd "attach 'ducklake:$CATALOG' as lake (data_path 's3://hash-integrations/$(openssl rand -hex 16)/'); call lake.set_option('data_inlining_row_limit', 0);" \
  < "$HASH_DBT_PROJECT/fixture.sql"
```

3. Run the jobs with a disposable Graph and the web, actor and service secret exported as described in HASH:

```bash
jobs=(docker compose -p tpch -f apps/hash-integrations/compose.yaml)
"${jobs[@]}" run --rm --build transform
"${jobs[@]}" run --rm --no-deps --build sink
"${jobs[@]}" run --rm --no-deps sink --instance tpch --verify-only
```

## Expected results

At scale `0.001` the fixture produces 7,895 entities and 20,400 links. Customers and suppliers belong to nations, nations to regions, and orders to customers. Each order line is identified by `orderkey:linenumber` and points to its order, supplier and part. At this scale `partsupp` has 800 rows but only 700 distinct supplier/part pairs. `supplies` sums availability per pair onto the link. The parity tests compare order line relationships and stock totals with bronze in both directions. The mappings reference an example namespace. The fixture tests projection only; delivery requires those exact types to exist in Graph.

To exercise a change, update one `bronze.customer.c_name` in the same catalog, repeat transform and sink, and confirm one patch, zero creations and zero archives. Repeat verification without changing the source. Never pass an incomplete snapshot to the runner.
