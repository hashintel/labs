# SAP Mock Data

`sap-mock-data` generates SAP-style master and transaction data with linked
records. The CLI, local notebooks, and Databricks notebooks all call
`generate_dataset`.

Pandas creates and updates tables. Both `generate` and `manifest` accept a
Delta warehouse directory (the original default) or a `.ducklake` catalog file.
For example, `sap-mock generate .mock-warehouse` still writes Delta tables using
`DeltaTableStore`. The dbt demo uses `DuckLakeTableStore` to write directly to
`bronze`. DuckDB downloads the DuckLake extension on first use. The Databricks
notebook supplies its own Unity Catalog adapter.

## Development environment

The library supports Python 3.11.18 through 3.14. Nix is an optional way to provide Python and system tools. Python dependencies come from `pyproject.toml` and are locked in `uv.lock`.

### Without Nix

For a reproducible development environment, install
[uv](https://docs.astral.sh/uv/) and run:

```console
uv sync --frozen
uv run sap-mock --help
uv build
```

Outside the Nix shell, `.python-version` selects Python 3.13.18. By default, uv downloads that runtime when it is not already installed.

The package also installs with venv and pip, without the lock file:

```console
python -m venv .venv
. .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -e .
sap-mock --help
```

For notebooks and local Spark, install the optional dependencies with uv:

```console
uv sync --frozen --extra spark --group notebook
uv run jupyter lab
```

Local Spark requires a Java 17 or newer JDK on `PATH` with `JAVA_HOME` set.
Databricks supplies its own Spark and Java runtime.

### With Nix

Both Nix shells provide Python 3.13.18 through a Python-only override, leaving the other nixpkgs packages unchanged. They set `UV_PYTHON` to that interpreter and disable uv's interpreter downloads through `UV_PYTHON_DOWNLOADS=never`. The flake refuses an interpreter version that differs from `.python-version`. Nix builds CPython locally when no binary substitute is available.

The uv commands are the same as without Nix:

```console
nix develop
uv sync --frozen
uv run sap-mock --help
uv build
```

For local Spark work, enter the JVM-enabled shell and install the Python extra:

```console
nix develop .#spark
uv sync --frozen --extra spark --group notebook
uv run jupyter lab
```

Only the notebooks import PySpark. The library and CLI run without Java or
Spark in either environment.

## DuckLake on S3 or MinIO

On Python 3.14, install the optional `ducklake-client` extra to configure S3 storage and open the catalog through `ducklake-client`. From this directory:

```sh
uv sync --locked --python 3.14 --extra ducklake-client
```

For `uv run`, include `--python 3.14 --extra ducklake-client` instead of `--python 3.12` in the example below. Local catalogs always use DuckDB directly. Without the extra (including Python 3.11–3.13), S3 also uses DuckDB directly with the same CLI options.

Keep the catalog file on disk. Without `--data-path`, the generator uses local storage. For the HASH demo, create the `hash-integrations` bucket and export `DBT_ENV_SECRET_S3_KEY` and `DBT_ENV_SECRET_S3_SECRET` in the same shell as the HASH runner. From Labs, use a fresh workspace and a unique prefix for each instance:

```sh
workspace=../hash/var/integrations/sap-mock
uv run --frozen --python 3.12 --project libs/sap-mock-data sap-mock generate \
  "$workspace/graph.ducklake" --seed 42 --scale-factor 0.1 --scenarios demo \
  --data-path s3://hash-integrations/sap-mock/ --s3-endpoint http://127.0.0.1:9000
```

This writes `bronze` directly and disables row inlining so even small tables use Parquet in object storage. Pass the same options to `sap-mock manifest` or a repeat generation. An existing catalog cannot switch storage locations. For AWS S3, omit `--s3-endpoint` to use DuckDB's AWS credential chain. Credentials are connection-scoped, not saved in the catalog.

## Library API

```python
from sap_mock_data import GenerationConfig, generate_dataset
from contextlib import closing
from sap_mock_data.storage import DuckLakeTableStore

with closing(DuckLakeTableStore(".mock-warehouse/graph.ducklake")) as store:
    result = generate_dataset(
        GenerationConfig(random_seed=42, scale_factor=1, scenarios="demo", currency="EUR"),
        store,
    )
print(result.table_count, result.row_counts)
```

Use a new or isolated warehouse path for each run. Generation overwrites its
tables and preserves unrelated tables in an existing store.

To keep tables in memory when using the library, use `MemoryTableStore`. `generate_dataset`
accepts any `TableStore` implementation, including the Databricks adapter in
`notebooks/databricks/Generate SAP Mock Data.py`.

Scenario selection accepts `demo`, `none`, `all`, a comma-separated string, or
a sequence of IDs. Explicit scenarios need configuration strings:

```python
GenerationConfig(
    scenarios=["SCN003"],
    scenario_configs={"SCN003": "2000,ALL,20250615,30"},
)
```

### Dataset size

`scale_factor` is a positive number or one of the size identifiers `S`,
`M`, `L`, `XL`. For a size identifier, `GenerationConfig` chooses each count from the ranges
below using `random_seed`. A numeric scale factor multiplies the default order,
customer, material, vendor, and site counts.

| size | products | suppliers | sites   | BOM depth | raw materials | customers | orders      |
| ---- | -------- | --------- | ------- | --------- | ------------- | --------- | ----------- |
| S    | 3        | 3-5       | 1-2     | 1         | 6-10          | 4-8       | 200-400     |
| M    | 10-50    | 20-30     | 4-5     | 1         | 27-42         | 25-40     | 4000-6000   |
| L    | 100-200  | 50-100    | 20-40   | 1         | 72-112        | 80-120    | 12000-20000 |
| XL   | 400-800  | 150-300   | 100-120 | 1         | 180-280       | 250-400   | 40000-80000 |

- The products column includes two fixed BOM parent materials, and the raw
  materials column includes three fixed BOM components.
- `num_customers`, `num_finished_goods`, `num_raw_materials`, `num_vendors`,
  `num_sites`, and `num_orders` set their counts directly, whichever form
  `scale_factor` takes.
- The first five sites are fixed plants. Further sites are generated with
  IDs from 6000 in steps of 10, and every fifth one is a production plant.
- The demo scenarios target IDs that exist at every size.
- Generation time grows with products times sites. `XL` takes over an hour.

### Timeframe

Set `GenerationConfig.timeframe` to generate activity within a date range.
Provide `start` and either `end` or a positive integer `duration_days`.
Both dates are included.

```python
from sap_mock_data import Timeframe

Timeframe(start="2026-01-05", end="2026-05-02")
Timeframe(start="2026-01-05", duration_days=14)
```

The CLI accepts `--start-date` with `--end-date` or `--duration-days`.
Order counts use the scale's annual count multiplied by `timeframe.days / 365`.
Set `num_orders` to choose the count directly. Scenarios may add orders.
Master-data counts stay the same. Existing records and planned dates may fall
outside the timeframe.

### Currency

`GenerationConfig.currency` sets the three-letter currency code used by all
monetary tables. It defaults to `EUR` and stores the code in uppercase. The CLI
accepts the same setting through `--currency`.

## CLI

```console
uv run sap-mock generate .mock-warehouse/graph.ducklake --scale-factor 0.1 --scenarios none --currency EUR
uv run sap-mock manifest .mock-warehouse/graph.ducklake --integrity --output manifest.json
uv run sap-mock --help
```

The manifest records schemas, row and null counts, and canonical content hashes.

## Notebooks

- `notebooks/Generate SAP Mock Data.ipynb` calls the library with Delta storage.
- `notebooks/Explore SAP Mock Data.ipynb` reads and summarizes generated tables.
- `notebooks/databricks/Generate SAP Mock Data.py` defines a notebook-local
  `SparkCatalogStore` and calls the same API.
- `notebooks/databricks/Node Impact Analysis.py` runs the node-impact analysis.

Spark is a storage adapter. Generation logic is in `src/sap_mock_data`.
Notebooks call that package.
