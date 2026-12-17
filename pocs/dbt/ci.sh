#!/usr/bin/env bash
# Run from Labs with an optional checkout of HASH for the graph integration tests.
set -euo pipefail
cd "$(dirname "$0")/../.."
project="$PWD/pocs/dbt/sap-demo"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HASH_DBT_CATALOG="$work/graph.ducklake"
uv run --frozen --python 3.12 --project libs/sap-mock-data sap-mock generate \
  "$HASH_DBT_CATALOG" --seed 42 --scale-factor 0.1 --scenarios demo

if [[ $# == 1 ]]; then
  "$1/libs/@local/integrations/dbt/run.sh" "$project" "$work"
  jq -e 'any(.results[]; .unique_id == "test.sap_graph.sales_order_parity" and .status == "pass")' \
    "$work/target/run_results.json" >/dev/null
  if [[ -n ${MANIFEST_OUTPUT:-} ]]; then
    cp "$work/target/manifest.json" "$MANIFEST_OUTPUT"
  fi
else
  # dbt parses unselected models too. Isolate staging from the external hash_graph package.
  mkdir "$work/models"
  cp "$project/dbt_project.yml" "$work/"
  cp -R "$project/models/staging" "$work/models/"
  dbt build --quiet --project-dir "$work" --profiles-dir "$PWD/pocs/dbt" \
    --select package:sap_graph --warn-error-options '{"error":["NoNodesForSelectionCriteria"]}' \
    --no-send-anonymous-usage-stats --no-version-check
fi
