#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0
#
# ci_gate.sh — the SINGLE entry point for the conformance-table CI job.
#
# .github/workflows/ci.yml calls only this script (after setting up python +
# pyyaml/jinja2/pytest). Add, remove, or reorder conformance gates HERE, not in
# the workflow file — parser devs own this script; workflow edits need no review
# of CI plumbing and no .github churn.
#
# Runs, in order (fail-fast):
#   1. Render both HTML charts from the manifest-pinned fixture snapshot.
#   2. Structural sanity on the rendered output (non-empty, expected case IDs).
#   3. Fixture-coverage + marker-registration lint (case-taxonomy.yaml, DIS-2442).
#   4. Chart-invariant / coverage pytest guards.
#
# Also runnable locally: conformance/utils/ci_gate.sh

set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

conformance/utils/render_table_v1.sh
conformance/utils/render_table_v2.sh
OUT=conformance/PARITY_v1.html
test -s "$OUT"
grep -q "TOOLCALLING.batch" "$OUT"
grep -q "REASONING.batch" "$OUT"
test -s conformance/CONFORMANCE_v2.html
echo "conformance matrix rendered: $(wc -c < "$OUT") bytes"
# The uploaded CI artifact name predates the v1/v2 split; keep it stable.
\cp -f "$OUT" conformance/utils/CONFORMITY.html

python3 conformance/utils/src/check_family_coverage.py --all

python3 -m pytest \
  conformance/utils/tests/test_chart_invariants.py \
  conformance/utils/tests/test_stream_on_batch.py \
  conformance/utils/tests/test_family_coverage.py -q
