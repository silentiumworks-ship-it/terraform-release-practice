#!/usr/bin/env bash
# 使い方: tf-apply.sh <環境> <plan の sha256>
set -euo pipefail
export TF_IN_AUTOMATION=1
cd "environments/$1"

actual=$(openssl dgst -sha256 -r tfplan | cut -d' ' -f1)
if [ "$actual" != "$2" ]; then
  echo "::error::承認された plan と中身が一致しません。適用を中止します。"
  exit 1
fi

terraform init -input=false
terraform apply -input=false tfplan
{
  echo "## $1 に反映済みのバージョン"
  echo '```json'
  terraform output -json deployed | jq .
  echo '```'
} >>"${GITHUB_STEP_SUMMARY:-/dev/stdout}"
