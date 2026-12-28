#!/usr/bin/env bash
# Purpose:
#   Cloud Agent 向けに、本リポジトリと外部 APM パッケージを
#   user-scope の apm install -g で導入する。
#   ルート apm.yml と .apm/ は配布物兼開発対象なので書き換えない。
#
# Processing:
#   1. credential 付き url.insteadOf を外した git 設定で
#      apm install -g --target cursor を実行する
#   2. ~/.agents/skills と ~/.cursor/commands へ展開されたことを確認する
#
# Example:
#   bash scripts/mise/apm-install-env.sh
#   mise run armyknife:apm:install:env
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

if [[ -n "${CURSOR_WORKSPACE:-}" && -d "${CURSOR_WORKSPACE}" ]]; then
  ROOT="${CURSOR_WORKSPACE}"
elif [[ -d '/agent/repos/flutter_armyknife' ]]; then
  ROOT='/agent/repos/flutter_armyknife'
elif [[ -f "${PWD}/apm.yml" || -f "${PWD}/.mise.toml" ]]; then
  ROOT="${PWD}"
fi

cd "${ROOT}"

export MISE_DATA_DIR="${MISE_DATA_DIR:-/opt/mise}"
export MISE_CONFIG_DIR="${MISE_CONFIG_DIR:-/opt/mise}"
export MISE_CACHE_DIR="${MISE_CACHE_DIR:-/opt/mise/cache}"
export MISE_TRUSTED_CONFIG_PATHS="${MISE_TRUSTED_CONFIG_PATHS:-/workspace:${ROOT}:/opt/armyknife-build:/agent:/agent/repos}"
export PATH="/opt/mise/shims:/usr/local/bin:${PATH}"

# shellcheck source=apm-run.sh
source "${SCRIPT_DIR}/apm-run.sh"

PACKAGES=(
  eaglesakura/flutter_armyknife#main
  eaglesakura/agent-skills/packages/agent-creator#main
  eaglesakura/agent-skills/packages/agentic-workspace#main
  eaglesakura/agent-skills/packages/coding-xm3#main
  eaglesakura/agent-skills/packages/cursor-extensions#main
  eaglesakura/agent-skills/packages/github#main
  eaglesakura/agent-skills/packages/ohitorisama#main
  eaglesakura/agent-skills/packages/flutter#main
)

apm_exec_with_sanitized_git install -g --target cursor --refresh --force --no-frozen "${PACKAGES[@]}"

require_skill() {
  local name="$1"
  if [[ ! -f "${HOME}/.agents/skills/${name}/SKILL.md" ]]; then
    echo "error: skill was not installed: ${HOME}/.agents/skills/${name}/SKILL.md" >&2
    exit 1
  fi
}

require_command() {
  local name="$1"
  if [[ ! -f "${HOME}/.cursor/commands/${name}" ]]; then
    echo "error: command was not installed: ${HOME}/.cursor/commands/${name}" >&2
    exit 1
  fi
}

# 本リポジトリの 16 SKILL
require_skill flutter-use-async-notify2
require_skill flutter-use-flutter-riverpod-watch-plus
require_skill flutter-use-future-context2-hooks
require_skill flutter-use-future-context2
require_skill flutter-use-logger-flutter
require_skill flutter-use-logger-grinder
require_skill flutter-use-logger
require_skill flutter-use-riverpod-container-async-test
require_skill flutter-use-riverpod-container-async
require_skill flutter-use-riverpod-container-builder
require_skill flutter-use-route-lifecycle-detector
require_skill flutter-use-state-stream-riverpod
require_skill flutter-use-state-stream
require_skill flutter-use-task-queue
require_skill flutter-use-test-context
require_skill flutter-use-time

# 外部 7 パッケージの主要 SKILL
require_skill tool-skill-creator-extension
require_skill workspace-layout
require_skill coding-execute
require_skill claude-alias-cursor
require_skill github-resolve-url-metadata
require_skill git-commit-comment-rule
require_skill flutter-app-debug

require_command plan.init.md
require_command github.create-pull-request.md

skill_count="$(find "${HOME}/.agents/skills" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')"
echo "apm env install ok: ${skill_count} skills under ${HOME}/.agents/skills"
