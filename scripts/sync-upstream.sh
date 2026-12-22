#!/usr/bin/env bash
# bash scripts/sync-upstream.sh
# 仅创建本地同步分支。冲突处理、验证和推送均在输出的独立工作区进行。
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
fail() { echo "$*" >&2; exit 1; }
clean() {
    [[ -z "$(git status --porcelain)" ]] || fail "请先提交工作区改动。"
    for state in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD rebase-merge rebase-apply; do
        [[ ! -e "$(git rev-parse --git-path "$state")" ]] || fail "请先完成 Git 操作 $state。"
    done
}

clean
case "$*" in
    "") [[ "$(git branch --show-current)" == main ]] || fail "请从 main 运行。" ;;
    --verify)
        [[ "$(git branch --show-current)" == codex/sync-upstream-* &&
            "$(git rev-parse --git-dir)" != "$(git rev-parse --git-common-dir)" ]] ||
            fail "请在独立的同步工作区执行 --verify。"
        ;;
    *) fail "用法 bash scripts/sync-upstream.sh [--verify]" ;;
esac

official=https://github.com/ddcat-ai/open-ai-canvas.git
if ! git remote get-url upstream >/dev/null 2>&1; then
    git remote add upstream "$official"
fi
case "$(git remote get-url upstream)" in
    "$official"|git@github.com:ddcat-ai/open-ai-canvas.git) ;;
    *) fail "upstream 未指向官方仓库，请检查 git remote -v。" ;;
esac
git fetch --no-tags origin main:refs/remotes/origin/main
git fetch --no-tags upstream main:refs/remotes/upstream/main
if [[ $# == 0 ]]; then
    base=main
    if git merge-base --is-ancestor main origin/main; then
        base=origin/main
    else
        git merge-base --is-ancestor origin/main main || fail "main 已分叉，请先与 origin/main 对齐。"
    fi
    if git merge-base --is-ancestor upstream/main "$base"; then
        echo "$base 已包含官方 main，无需合并。"
        exit 0
    fi
    name="sync-upstream-$(date +%Y%m%d-%H%M%S)"
    dir="$PWD/.local/tmp/$name"
    mkdir -p .local/tmp
    git worktree add -b "codex/$name" "$dir" "$base"
    cd "$dir"
    echo "工作区 $PWD"
    echo "若有冲突，请在此目录解决后执行 git add、git merge --continue，再运行 bash scripts/sync-upstream.sh --verify。"
    git merge --no-ff upstream/main -m "chore(sync): 官方源码 - 合并上游 main 至 $(git rev-parse --short upstream/main)"
fi

for ref in origin/main upstream/main; do
    git merge-base --is-ancestor "$ref" HEAD || fail "当前提交未包含 $ref，请先更新同步分支。"
done
node_ready() {
    node -e 'const [a,b]=process.versions.node.split(".").map(Number); process.exit(a>22 || (a===22 && b>=19) ? 0 : 1)'
}
if ! node_ready; then
    export PATH="${NVM_DIR:-$HOME/.nvm}/versions/node/v22.19.0/bin:$PATH"
    node_ready || fail "需要 Node >= 22.19.0"
fi
(cd web && bun install --frozen-lockfile)
(cd backend/agent-runtime/pi && npm ci --no-audit --no-fund)
(cd backend && go list ./... >/dev/null)
clean
bun scripts/verify-before-push.mjs
clean
echo "验证通过，未推送。工作区 $PWD"
echo "推送分支并创建 PR 时请保留合并历史，避免 squash。"
