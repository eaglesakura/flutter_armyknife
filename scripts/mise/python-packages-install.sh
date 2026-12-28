#!/usr/bin/env bash
# Purpose:
#   mise 管理の python3 へ、skill-creator 検証に必要な固定 Python パッケージを入れる。
#
# Example:
#   bash scripts/mise/python-packages-install.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REQUIREMENTS="${SCRIPT_DIR}/python-requirements.txt"
PINNED_PYYAML="6.0.5"

export MISE_DATA_DIR="${MISE_DATA_DIR:-/opt/mise}"
export MISE_CONFIG_DIR="${MISE_CONFIG_DIR:-/opt/mise}"
export MISE_CACHE_DIR="${MISE_CACHE_DIR:-/opt/mise/cache}"
export PATH="/opt/mise/shims:/usr/local/bin:${PATH}"

if [[ ! -f "${REQUIREMENTS}" ]]; then
  echo "error: missing ${REQUIREMENTS}" >&2
  exit 1
fi

if ! mise exec -- python3 -c 'import sys' >/dev/null 2>&1; then
  echo "error: mise python3 is not available" >&2
  exit 1
fi

current_version="$(mise exec -- python3 -c 'import yaml; print(yaml.__version__)' 2>/dev/null || true)"
if [[ "${current_version}" == "${PINNED_PYYAML}" ]]; then
  echo "PyYAML ${PINNED_PYYAML} already installed for $(mise exec -- python3 -c 'import sys; print(sys.executable)')"
  exit 0
fi

mise exec -- python3 -m pip install --no-cache-dir --disable-pip-version-check -r "${REQUIREMENTS}"

installed_version="$(mise exec -- python3 -c 'import yaml; print(yaml.__version__)')"
if [[ "${installed_version}" != "${PINNED_PYYAML}" ]]; then
  echo "error: expected PyYAML ${PINNED_PYYAML}, got ${installed_version}" >&2
  exit 1
fi

echo "PyYAML ${installed_version} installed for $(mise exec -- python3 -c 'import sys; print(sys.executable)')"
