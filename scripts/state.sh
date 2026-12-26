#!/usr/bin/env bash
# 練習版の state の置き場（会社では Azure Storage などが受け持つ部分）
#   state.sh get <環境>     ブランチ state/<環境> から .state/ に取り出す
#   state.sh commit <環境>  .state/ の中身のコミットを作り、その番号を出力する
set -euo pipefail
ref="refs/heads/state/$2"
file=".state/$2.tfstate"

# 0: ある / 2: まだ無い / それ以外: 通信などの失敗（初回と取り違えないよう止める）
code=0
git ls-remote --exit-code origin "$ref" >/dev/null || code=$?
case $code in
  0)
    git fetch -q origin "$ref"
    parent=$(git rev-parse FETCH_HEAD)
    ;;
  2) parent="" ;;
  *)
    echo "::error::state の置き場を確認できません。" >&2
    exit "$code"
    ;;
esac

case $1 in
  get)
    mkdir -p .state
    if [ -n "$parent" ]; then
      git show "$parent:terraform.tfstate" >"$file"
    else
      echo "$2 の state はまだありません。初回として始めます。"
    fi
    ;;
  commit)
    [ -f "$file" ] || exit 0
    blob=$(git hash-object -w "$file")
    tree=$(printf '100644 blob %s\tterraform.tfstate\n' "$blob" | git mktree)
    export GIT_AUTHOR_NAME="github-actions[bot]" GIT_COMMITTER_NAME="github-actions[bot]"
    export GIT_AUTHOR_EMAIL="41898282+github-actions[bot]@users.noreply.github.com"
    export GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"
    git commit-tree "$tree" ${parent:+-p "$parent"} -m "state($2): ${GITHUB_RUN_ID:-local}"
    ;;
  *)
    echo "使い方: state.sh <get|commit> <環境>" >&2
    exit 1
    ;;
esac
