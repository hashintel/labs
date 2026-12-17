import unittest
from contextlib import closing
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

import duckdb
import pandas as pd

from sap_mock_data.storage import DuckLakeTableStore


class DuckLakeStorageTests(unittest.TestCase):
    def test_reject_invalid_s3_configuration_before_creating_catalog(self):
        with TemporaryDirectory() as root, patch.dict("os.environ", {}, clear=True):
            catalog = Path(root) / "graph.ducklake"
            endpoint = "http://127.0.0.1:9000"
            with self.assertRaisesRegex(ValueError, "requires --data-path"):
                DuckLakeTableStore(catalog, s3_endpoint=endpoint)
            with self.assertRaisesRegex(ValueError, "S3 data path"):
                DuckLakeTableStore(catalog, data_path="s3://bucket/")
            with self.assertRaisesRegex(ValueError, "DBT_ENV_SECRET_S3_KEY"):
                DuckLakeTableStore(
                    catalog, data_path="s3://bucket/demo/", s3_endpoint=endpoint
                )
            self.assertFalse(catalog.exists())

    def test_bronze_round_trip_and_schema_isolation(self):
        with TemporaryDirectory() as directory:
            catalog = Path(directory) / "with spaces" / "graph.ducklake"
            with closing(DuckLakeTableStore(catalog)) as store:
                store.save("Example", pd.DataFrame({"value": [1]}))
                store.save("example", pd.DataFrame({"value": [2]}))
                store.save("EXAMPLE", pd.DataFrame({"value": [3]}), mode="append")
                self.assertTrue(store.exists("Example"))
                self.assertFalse(store.exists("missing"))

            with duckdb.connect(f"ducklake:{catalog}") as db:
                db.execute(
                    "CREATE SCHEMA silver; CREATE TABLE silver.other AS SELECT 1"
                )
                rows = db.execute("SELECT VALUE FROM bronze.example ORDER BY VALUE")
                self.assertEqual(rows.fetchall(), [(2,), (3,)])

            with closing(DuckLakeTableStore(catalog, read_only=True)) as store:
                self.assertEqual(store.tables(), ["example"])
                self.assertEqual(sorted(store.read("Example").VALUE), [2, 3])
