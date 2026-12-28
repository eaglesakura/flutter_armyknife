#!/usr/bin/env bash
# Purpose:
#   Cloud Agent の boot ごとに、user-scope の APM パッケージを main 最新へ更新する。
#   install はビルド時のスナップショットに残るため、起動時に再取得する。
#
# Example:
#   bash scripts/mise/cloud-agent-start.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

if [[ -n "${CURSOR_WORKSPACE:-}" && -d "${CURSOR_WORKSPACE}" ]]; then
  ROOT="${CURSOR_WORKSPACE}"
elif [[ -d '/agent/repos/flutter_armyknife' ]]; then
  ROOT='/agent/repos/flutter_armyknife'
elif [[ -f "${PWD}/.mise.toml" || -f "${PWD}/apm.yml" ]]; then
  ROOT="${PWD}"
fi

cd "${ROOT}"

export MISE_DATA_DIR="${MISE_DATA_DIR:-/opt/mise}"
export MISE_CONFIG_DIR="${MISE_CONFIG_DIR:-/opt/mise}"
export MISE_CACHE_DIR="${MISE_CACHE_DIR:-/opt/mise/cache}"
export MISE_TRUSTED_CONFIG_PATHS="${MISE_TRUSTED_CONFIG_PATHS:-/workspace:${ROOT}:/opt/armyknife-build:/agent:/agent/repos}"
export PATH="/opt/mise/shims:/usr/local/bin:${PATH}"

bash "${SCRIPT_DIR}/apm-install-env.sh"
