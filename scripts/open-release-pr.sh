#!/usr/bin/env bash
# 使い方: open-release-pr.sh <staging|production> '{"app-a":"1.4.0"}'
set -euo pipefail
target=$1
versions=$2
file="environments/$target/versions.auto.tfvars.json"

jq -e 'length > 0 and all(.[]; type == "string" and test("^[0-9]+\\.[0-9]+\\.[0-9]+([-.][0-9A-Za-z.-]+)?$"))' <<<"$versions" >/dev/null ||
  { echo "::error::バージョンは 1.4.0 の形で入れてください。"; exit 1; }
jq -e --argjson v "$versions" '.app_versions as $now | all($v | keys[]; in($now))' "$file" >/dev/null ||
  { echo "::error::$file に無いアプリ名です。"; exit 1; }

jq --argjson v "$versions" '.app_versions += $v' "$file" >"$file.new"
mv "$file.new" "$file"
if git diff --quiet -- "$file"; then
  echo "::warning::$target は既にこのバージョンです。PR は作りません。"
  exit 0
fi

label=$(jq -r 'to_entries | map("\(.key) \(.value)") | join(", ")' <<<"$versions")
branch="release/$target/${GITHUB_RUN_ID:-local}-${GITHUB_RUN_ATTEMPT:-1}"
git switch -c "$branch"
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git add -- "$file"
git commit -m "release($target): $label"
git push origin "HEAD:refs/heads/$branch"
gh pr create --base main --head "$branch" \
  --title "リリース（$target）: $label" \
  --body "$target のバージョンを $label に変更します。マージすると $target への反映が始まります。"
