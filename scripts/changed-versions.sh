#!/usr/bin/env bash
# 使い方: changed-versions.sh <環境> <マージ前のコミット>
# 変わったアプリだけを {"app-a":"1.4.0"} の形で出力する
set -euo pipefail
file="environments/$1/versions.auto.tfvars.json"
old=$(git show "$2:$file" 2>/dev/null || echo '{"app_versions":{}}')
versions=$(jq -c --argjson old "$old" \
  '.app_versions | with_entries(select(.value != $old.app_versions[.key]))' "$file")
echo "versions=$versions" >>"${GITHUB_OUTPUT:-/dev/stdout}"
