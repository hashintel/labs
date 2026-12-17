"""The ``sap-mock`` command."""

from __future__ import annotations

import argparse
import json
import math
from collections.abc import Sequence
from contextlib import closing, nullcontext
from importlib.metadata import version
from pathlib import Path

from .. import GenerationConfig, Timeframe, generate_dataset
from ..config import SIZE_KNOB_RANGES
from ..storage import DeltaTableStore, DuckLakeTableStore
from ..validation import build_manifest, integrity_report


def _scale_factor(value: str) -> float | str:
    try:
        number = float(value)
    except ValueError:
        letter = value.strip().upper()
        if letter in SIZE_KNOB_RANGES:
            return letter
        raise argparse.ArgumentTypeError(
            f"must be a positive number or one of {', '.join(SIZE_KNOB_RANGES)}; "
            f"got {value!r}"
        )
    if not (number > 0 and math.isfinite(number)):
        raise argparse.ArgumentTypeError(
            f"must be a positive finite number; got {value}"
        )
    return number


def _scenario_configs(values: Sequence[str]) -> dict[str, str]:
    configs: dict[str, str] = {}
    for value in values:
        scenario_id, separator, config = value.partition("=")
        if not separator:
            raise argparse.ArgumentTypeError(
                f"scenario config must be SCNxxx=value, got {value!r}"
            )
        configs[scenario_id.upper()] = config
    return configs


def _open_store(path: Path, args: argparse.Namespace, *, read_only: bool = False):
    if path.parts[:1] == ("s3:",):
        raise ValueError("Pass a local .ducklake catalog and use --data-path for S3")
    # Existing directories are Delta warehouses, even if named *.ducklake.
    if path.is_file() or (path.suffix.lower() == ".ducklake" and not path.is_dir()):
        return closing(
            DuckLakeTableStore(
                path,
                read_only=read_only,
                data_path=args.data_path,
                s3_endpoint=args.s3_endpoint,
            )
        )
    if args.data_path or args.s3_endpoint:
        raise ValueError("S3 storage requires a local .ducklake catalog file")
    return nullcontext(DeltaTableStore(path))


def _parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="sap-mock",
        description="Generate and inspect synthetic SAP tables in Delta or DuckLake.",
    )
    parser.add_argument(
        "--version", action="version", version=f"%(prog)s {version('sap-mock-data')}"
    )
    commands = parser.add_subparsers(dest="command", required=True)

    generate = commands.add_parser("generate", help="generate a dataset")
    storage_help = "Delta warehouse directory or .ducklake catalog file (bronze schema)"
    generate.add_argument("output", type=Path, help=storage_help)
    generate.add_argument("--seed", type=int, default=42)
    generate.add_argument("--start-date")
    timeframe_end = generate.add_mutually_exclusive_group()
    timeframe_end.add_argument("--end-date")
    timeframe_end.add_argument(
        "--duration-days", type=int, help="timeframe length in days, for example 14"
    )
    generate.add_argument(
        "--scale-factor",
        type=_scale_factor,
        default=1.0,
        help="numeric multiplier, or a dataset size: S, M, L, XL",
    )
    generate.add_argument("--orders", type=int)
    generate.add_argument("--customers", type=int)
    generate.add_argument("--finished-goods", type=int)
    generate.add_argument("--raw-materials", type=int)
    generate.add_argument("--vendors", type=int)
    generate.add_argument("--sites", type=int)
    generate.add_argument("--currency", default="EUR")
    generate.add_argument(
        "--scenarios",
        default="demo",
        help="demo, none, all, or a comma-separated SCNxxx list",
    )
    generate.add_argument(
        "--scenario-config",
        action="append",
        default=[],
        metavar="SCNxxx=VALUE",
        help="scenario configuration; repeat for multiple scenarios",
    )
    generate.add_argument("--dirty-data", action="store_true")
    generate.add_argument("--dirty-data-rate", type=float, default=0.05)
    generate.add_argument(
        "--manifest", type=Path, help="write a canonical JSON manifest after generation"
    )

    manifest = commands.add_parser("manifest", help="describe an existing warehouse")
    manifest.add_argument("warehouse", type=Path, help=storage_help)
    manifest.add_argument("--output", type=Path)
    manifest.add_argument("--integrity", action="store_true")
    for command in (generate, manifest):
        command.add_argument(
            "--data-path",
            help="DuckLake data prefix (s3://bucket/prefix/); default: local files",
        )
        command.add_argument(
            "--s3-endpoint",
            help="MinIO URL using DBT_ENV_SECRET_S3_KEY and DBT_ENV_SECRET_S3_SECRET; default: AWS credential chain",
        )
    return parser


def _write_json(payload: object, output: Path | None) -> None:
    rendered = json.dumps(payload, indent=2, sort_keys=True) + "\n"
    if output:
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(rendered)
    else:
        print(rendered, end="")


def main(argv: Sequence[str] | None = None) -> int:
    parser = _parser()
    args = parser.parse_args(argv)
    if args.command == "generate":
        try:
            scenario_configs = _scenario_configs(args.scenario_config)
            timeframe = None
            if args.start_date or args.end_date or args.duration_days is not None:
                if not args.start_date:
                    raise ValueError(
                        "--start-date is required with --end-date or --duration-days"
                    )
                timeframe = Timeframe(
                    args.start_date, end=args.end_date, duration_days=args.duration_days
                )
            config = GenerationConfig(
                timeframe=timeframe,
                random_seed=args.seed,
                scale_factor=args.scale_factor,
                num_orders=args.orders,
                num_customers=args.customers,
                num_finished_goods=args.finished_goods,
                num_raw_materials=args.raw_materials,
                num_vendors=args.vendors,
                num_sites=args.sites,
                currency=args.currency,
                scenarios=args.scenarios,
                scenario_configs=scenario_configs,
                generate_dirty_data=args.dirty_data,
                dirty_data_rate=args.dirty_data_rate,
            )
            output_store = _open_store(args.output, args)
        except (argparse.ArgumentTypeError, ValueError) as error:
            parser.error(str(error))
        with output_store as store:
            result = generate_dataset(config, store)
            if args.manifest:
                _write_json(build_manifest(store), args.manifest)
        print(
            f"[sap-mock] generated {result.table_count} tables and "
            f"{sum(result.row_counts.values())} rows in {args.output.resolve()}"
        )
        return 0

    try:
        input_store = _open_store(args.warehouse, args, read_only=True)
    except ValueError as error:
        parser.error(str(error))
    with input_store as store:
        payload: dict[str, object] = build_manifest(store)
        if args.integrity:
            payload["integrity"] = integrity_report(store)
    _write_json(payload, args.output)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
