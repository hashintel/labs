"""SAP tables in the bronze schema of a local DuckLake catalog."""

from pathlib import Path

import duckdb
import pandas as pd


def _table(name: str) -> str:
    return 'bronze."' + name.lower().replace('"', '""') + '"'


class DuckLakeTableStore:
    def __init__(self, catalog: str | Path, *, read_only: bool = False):
        path = Path(catalog).expanduser().resolve()
        if not read_only:
            path.parent.mkdir(parents=True, exist_ok=True)
        self.connection = duckdb.connect(f"ducklake:{path}", read_only=read_only)
        if not read_only:
            self.connection.execute("CREATE SCHEMA IF NOT EXISTS bronze")

    def close(self) -> None:
        self.connection.close()

    def save(self, name: str, frame: pd.DataFrame, mode: str = "overwrite") -> None:
        if mode not in ("overwrite", "append"):
            raise ValueError(f"Unsupported mode: {mode}")
        table = _table(name)
        statement = f"CREATE OR REPLACE TABLE {table} AS"
        if mode == "append" and self.exists(name):
            statement = f"INSERT INTO {table} BY NAME"
        self.connection.register("incoming", frame.rename(columns=str.upper))
        try:
            self.connection.execute(f"{statement} SELECT * FROM incoming")
        finally:
            self.connection.unregister("incoming")

    def read(self, name: str) -> pd.DataFrame:
        return self.connection.execute(f"SELECT * FROM {_table(name)}").fetchdf()

    def exists(self, name: str) -> bool:
        return name.lower() in self.tables()

    def tables(self) -> list[str]:
        rows = self.connection.execute("SHOW TABLES FROM bronze").fetchall()
        return sorted(row[0] for row in rows)
