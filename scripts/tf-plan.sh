#!/usr/bin/env bash
# 使い方: tf-plan.sh <環境>
set -euo pipefail
export TF_IN_AUTOMATION=1
cd "environments/$1"

terraform init -input=false
code=0
terraform plan -input=false -lock=false -detailed-exitcode -out=tfplan || code=$?
case $code in
  0) changes=false ;;
  2) changes=true ;;
  *) exit "$code" ;;
esac

{
  echo "## $1 の plan"
  if [ "$changes" = false ]; then
    echo "変更はありません。"
  else
    echo '```text'
    terraform show -no-color tfplan
    echo '```'
  fi
} >>"${GITHUB_STEP_SUMMARY:-/dev/stdout}"

sha256=$(openssl dgst -sha256 -r tfplan | cut -d' ' -f1)
printf 'changes=%s\nsha256=%s\n' "$changes" "$sha256" >>"${GITHUB_OUTPUT:-/dev/stdout}"
