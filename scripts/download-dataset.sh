#!/usr/bin/env bash
# Download ONLY this shard's OpenRCA telemetry dates from the pinned Hugging Face
# mirror of the official dataset (cdreetz/OpenRCA, revision 7a29a7c3600cc07b7760a6c5097d36ac8573f039).
#
# The Google Drive folder is rate-limited ("Too many users have viewed or
# downloaded this file recently") and gdown would fetch the whole 68.7 GB archive
# before filtering. Filtering through allow_patterns fetches only the date
# directories this shard owns and fails hard if any expected date is absent.
set -euo pipefail

echo "=========================================="
echo "OpenRCA Dataset Download — AgentiX-E/openrca-market-cloudbed-2"
echo "=========================================="
df -h . | tail -1 || true

python3 -m pip install --quiet huggingface_hub

BASE="Market/cloudbed-2/telemetry"
REV="7a29a7c3600cc07b7760a6c5097d36ac8573f039"
DATES=("2022_03_20" "2022_03_21")

python3 - "$BASE" "$REV" "${DATES[@]}" <<'PY'
import os, shutil, sys
from huggingface_hub import snapshot_download

base, rev = sys.argv[1], sys.argv[2]
dates = sys.argv[3:]
patterns = [f"{base}/{d}/**" for d in dates]
print(f"Downloading {len(dates)} date slice(s) of {base} at revision {rev}...")
snapshot_download(
    repo_id="cdreetz/OpenRCA",
    repo_type="dataset",
    revision=rev,
    local_dir="dataset_hf",
    allow_patterns=patterns,
    token=os.environ.get("HF_TOKEN") or None,
)
for d in dates:
    src = os.path.join("dataset_hf", base, d)
    dst = os.path.join("dataset", base, d)
    if not os.path.isdir(src):
        sys.exit(f"FATAL: missing downloaded date {d} at {src}")
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if os.path.exists(dst):
        shutil.rmtree(dst)
    shutil.move(src, dst)
PY

for d in "${DATES[@]}"; do
  if [ ! -d "dataset/$BASE/$d" ] || [ -z "$(ls -A "dataset/$BASE/$d")" ]; then
    echo "FATAL: dataset/$BASE/$d missing or empty"
    exit 1
  fi
done

rm -rf dataset_hf
echo "→ Final dataset:"
du -sh dataset/
echo "✅ Done — AgentiX-E/openrca-market-cloudbed-2"
