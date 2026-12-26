#!/usr/bin/env bash
# 練習用の「公開」リポジトリを自分の GitHub に作り、承認の設定まで済ませる
# 使い方: bash setup.sh <新しいリポジトリ名> --public
set -euo pipefail
name=${1:-}
if [ -z "$name" ] || [ "${2:-}" != "--public" ]; then
  echo "使い方: bash setup.sh <新しいリポジトリ名> --public（誰でも見られるリポジトリを作ります）" >&2
  exit 1
fi
src=$(cd "$(dirname "$0")" && pwd)
login=$(gh api user --jq .login)
id=$(gh api user --jq .id)
repo="$login/$name"
if gh repo view "$repo" >/dev/null 2>&1; then
  echo "$repo は既にあります。別の名前にしてください。" >&2
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -R "$src/." "$work/"
cd "$work"
rm -rf .git .state environments/*/.terraform environments/*/tfplan
git init -q -b main
# 公開されるコミットに、普段のメールアドレスを載せない
git config user.name "$login"
git config user.email "$id+$login@users.noreply.github.com"
git add -A
# [skip ci]: 承認の設定が終わる前に、反映が始まるのを防ぐ
git commit -qm "練習を始める [skip ci]"

gh repo create "$repo" --public --source . --remote origin --push \
  --description "GitHub Actions と Terraform のリリース練習"
gh api -X PUT "repos/$repo/actions/permissions/workflow" \
  -f default_workflow_permissions=read -F can_approve_pull_request_reviews=true

for env in staging-plan staging staging-verified production-plan production; do
  case $env in
    staging-verified | production) reviewers="[{\"type\":\"User\",\"id\":$id}]" ;;
    *) reviewers="[]" ;;
  esac
  # 1人で練習するため、自分が始めた実行も自分で承認できるようにする
  gh api -X PUT "repos/$repo/environments/$env" --input - >/dev/null <<JSON
{"reviewers": $reviewers, "prevent_self_review": false,
 "deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}}
JSON
  gh api -X POST "repos/$repo/environments/$env/deployment-branch-policies" -f name=main >/dev/null
  echo "環境を設定しました: $env"
done
echo "準備ができました: https://github.com/$repo/actions"
