#!/usr/bin/env bash
# Purpose:
#   Cloud Agent の install フェーズで mise ツール、Dart 依存、APM SKILL を揃える。
#
# Processing:
#   1. ワークスペースへ移動し mise の PATH / データディレクトリを設定する
#   2. mise trust / mise install で .mise.toml のツールを揃える
#   3. skill-creator 用の固定 Python パッケージを入れる
#   4. dart pub get する
#   5. 本リポジトリと外部 APM パッケージを user-scope の apm install -g で導入する
#
# Example:
#   bash scripts/mise/cloud-agent-install.sh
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

if [[ -f "${ROOT}/.mise.toml" ]]; then
  mise trust
  mise install
  mise reshim
else
  echo "error: .mise.toml not found: ${ROOT}" >&2
  exit 1
fi

bash "${SCRIPT_DIR}/python-packages-install.sh"

mise exec -- dart pub get

bash "${SCRIPT_DIR}/apm-install-env.sh"
