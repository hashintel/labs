"""Local DuckLake metadata with bronze data on disk or in S3."""

import os
from importlib.util import find_spec
from pathlib import Path
from urllib.parse import urlsplit

import duckdb
import pandas as pd


def _table(name: str) -> str:
    return 'bronze."' + name.lower().replace('"', '""') + '"'


def _s3_options(data_path: str, endpoint: str | None) -> dict:
    location = urlsplit(data_path)
    if (
        location.scheme != "s3"
        or not location.netloc
        or not location.path.strip("/")
        or location.query
        or location.fragment
        or "@" in location.netloc
    ):
        raise ValueError("Expected an S3 data path like s3://bucket/demo-prefix/")
    if not endpoint:
        return {}

    server = urlsplit(endpoint)
    if (
        server.scheme not in ("http", "https")
        or not server.hostname
        or server.username is not None
        or server.path not in ("", "/")
        or server.query
        or server.fragment
    ):
        raise ValueError("Expected an S3 endpoint like http://127.0.0.1:9000")
    key = os.getenv("DBT_ENV_SECRET_S3_KEY")
    secret = os.getenv("DBT_ENV_SECRET_S3_SECRET")
    if not key or not secret:
        raise ValueError("Set DBT_ENV_SECRET_S3_KEY and DBT_ENV_SECRET_S3_SECRET")
    return {
        "key_id": key,
        "secret_access_key": secret,
        "endpoint": server.netloc,
        "use_ssl": server.scheme == "https",
        "url_style": "path",
        "region": "us-east-1",
    }


def _connect(path: Path, read_only: bool, data_path: str | None, endpoint: str | None):
    options = _s3_options(data_path, endpoint) if data_path else {}
    if data_path and find_spec("ducklake_client") is not None:
        from ducklake_client import DuckDBCatalog, DuckLake, S3Storage

        location = urlsplit(data_path)
        secret = {"scope": data_path}
        if not endpoint:
            secret["provider"] = "credential_chain"
        lake = DuckLake(
            catalog=DuckDBCatalog(path),
            storage=S3Storage(
                bucket=location.netloc,
                prefix=location.path.lstrip("/"),
                extra_secret_options=secret,
                **options,
            ),
            attach_options={"read_only": True} if read_only else {},
        )
        return lake.connection

    # Native DuckDB keeps local use and Python 3.11–3.13 independent of the extra.
    db = duckdb.connect()
    try:
        params = {"catalog": f"ducklake:{path}"}
        attach = ["READ_ONLY"] if read_only else []
        if data_path:
            if endpoint:
                db.execute("LOAD httpfs")
                db.execute(
                    """CREATE TEMPORARY SECRET sap_data (
                        TYPE s3, KEY_ID $key_id, SECRET $secret_access_key, SCOPE $scope,
                        ENDPOINT $endpoint, USE_SSL $use_ssl, URL_STYLE $url_style, REGION $region
                    )""",
                    {"scope": data_path, **options},
                )
            else:
                db.execute(
                    "CREATE TEMPORARY SECRET sap_data (TYPE s3, PROVIDER credential_chain, SCOPE $scope)",
                    {"scope": data_path},
                )
            if not path.exists() and not read_only:
                attach.append("DATA_PATH $data_path")
                params["data_path"] = data_path
        suffix = f" ({', '.join(attach)})" if attach else ""
        db.execute(f"ATTACH $catalog AS lake{suffix}", params)
        return db
    except Exception:
        db.close()
        raise


class DuckLakeTableStore:
    def __init__(
        self,
        catalog: str | Path,
        *,
        read_only: bool = False,
        data_path: str | None = None,
        s3_endpoint: str | None = None,
    ):
        if s3_endpoint and not data_path:
            raise ValueError("--s3-endpoint requires --data-path")
        path = Path(catalog).expanduser().resolve()
        if not read_only:
            path.parent.mkdir(parents=True, exist_ok=True)
        if data_path is not None:
            data_path = data_path.rstrip("/") + "/"
        self.connection = _connect(path, read_only, data_path, s3_endpoint)
        try:
            self.connection.execute("USE lake")
            actual = self.connection.execute(
                "SELECT data_path FROM ducklake_settings('lake')"
            ).fetchone()[0]
            if (data_path or actual.startswith("s3://")) and data_path != actual:
                raise ValueError("--data-path must match the existing DuckLake catalog")
            if not read_only:
                if data_path:
                    self.connection.execute(
                        "CALL lake.set_option('data_inlining_row_limit', 0)"
                    )
                self.connection.execute("CREATE SCHEMA IF NOT EXISTS bronze")
        except Exception:
            self.close()
            raise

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
