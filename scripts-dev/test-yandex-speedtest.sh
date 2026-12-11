#!/bin/sh
set -eu
base=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cli="$base/scripts/usr/bin/qmanager_yandex-internetometer"
engine="$base/scripts/usr/bin/qmanager_yandex-transfer"
sh -n "$cli"
sh -n "$engine"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export YANDEX_INTERNETOMETER_STATE_DIR="$tmp/state"
export YANDEX_INTERNETOMETER_HISTORY_DIR="$tmp/history"
export YANDEX_INTERNETOMETER_VERSION_FILE="$tmp/version"
printf '2.2.2\n' > "$tmp/version"
sh "$cli" status | jq -e '.ok == true and .running == false and .download_mbps == null and .version == "2.2.2"'
sh "$cli" stop | jq -e '.ok == true and .running == false'
sh "$cli" history | jq -e '.ok == true and .records == []'
printf '%s\n' '{"ok":true,"running":true}' > "$tmp/state/result.json"
sh "$cli" status | jq -e '.ok == false and .running == false and .phase == "error"'
echo "Yandex offline state checks passed"
