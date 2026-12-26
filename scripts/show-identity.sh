#!/usr/bin/env bash
# GitHub が発行する身分証（OIDC トークン）の中身を表示する。トークン自体は表示しない。
# 会社では Azure が、ここに出る sub を登録内容と照合する。
set -euo pipefail
token=$(curl -fsS -H "Authorization: bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" \
  "$ACTIONS_ID_TOKEN_REQUEST_URL&audience=practice" | jq -r .value)
echo "::add-mask::$token"
{
  echo "### このジョブの身分証"
  echo '```json'
  jq -R 'split(".")[1] | gsub("-"; "+") | gsub("_"; "/") | . + "=" * ((4 - length % 4) % 4)
    | @base64d | fromjson
    | {sub, environment, iss, aud, runner_environment, "有効な秒数": (.exp - .iat)}' <<<"$token"
  echo '```'
} | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
