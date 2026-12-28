# shellcheck shell=bash
# apm 0.30 以降は、認証情報を含む url.*.insteadOf があると
# github.com 上の依存取得を拒否する。
# Cloud Agent はその rewrite を ~/.gitconfig に書く。
# 対象は https / http と ssh / git+ssh の双方。
# apm プロセスにだけ、その節を外した gitconfig を渡す。
# 認証そのものは gh / GITHUB_TOKEN / git credential に残す。
#
# git config --file --includes --null --list で include / includeIf を展開し、
# 行頭空白や [URL] のような表記ゆれも git 自身に正規化させる。
# 展開後の include 行は残さない。残すと元ファイルの rewrite が再読込される。
# git config --list が失敗したら導入を止め、一時ファイルは trap で消す。

is_credential_url_rewrite_key() {
  local key="$1"

  # https://user:token@host / http://user:token@host
  if [[ "${key}" =~ ^url\.https?://[^[:space:]]*@ ]]; then
    return 0
  fi
  # ssh://user:token@host / git+ssh://user:token@host
  if [[ "${key}" =~ ^url\.(ssh|git\+ssh)://[^[:space:]]*@ ]]; then
    return 0
  fi
  # 上記以外でも userinfo (@) を含む url.* rewrite は落とす
  if [[ "${key}" =~ ^url\.[^[:space:]]*@ ]]; then
    return 0
  fi
  return 1
}

write_apm_gitconfig_without_credential_urls() {
  local src="$1"
  local dst="$2"
  local entry key value
  local list_file

  : >"${dst}"
  chmod 600 "${dst}"
  if [[ ! -f "${src}" ]]; then
    return 0
  fi

  list_file="$(mktemp)"
  chmod 600 "${list_file}"
  # 呼び出し側の RETURN trap と共存させるため、ここではファイル単位で消す
  if ! git config --file "${src}" --includes --null --list >"${list_file}"; then
    rm -f "${list_file}"
    echo "error: failed to read git config: ${src}" >&2
    return 1
  fi

  while IFS= read -r -d '' entry; do
    key="${entry%%$'\n'*}"
    value="${entry#*$'\n'}"

    # include 先の値は --includes で既に展開済み
    if [[ "${key}" =~ ^include(if\..+)?\.path$ ]]; then
      continue
    fi
    # credential 付き rewrite だけ落とす。user/pass を含まない insteadOf は残す
    if is_credential_url_rewrite_key "${key}"; then
      continue
    fi

    if ! git config --file "${dst}" --add "${key}" "${value}"; then
      rm -f "${list_file}"
      echo "error: failed to write sanitized git config: ${dst}" >&2
      return 1
    fi
  done <"${list_file}"

  rm -f "${list_file}"
}

apm_exec_with_sanitized_git() {
  local src dst status=0
  src="${GIT_CONFIG_GLOBAL:-${HOME}/.gitconfig}"
  dst="$(mktemp)"
  chmod 600 "${dst}"
  trap 'rm -f "${dst}"' RETURN

  if ! write_apm_gitconfig_without_credential_urls "${src}" "${dst}"; then
    trap - RETURN
    rm -f "${dst}"
    return 1
  fi

  GIT_CONFIG_GLOBAL="${dst}" mise exec -- apm "$@" || status=$?
  trap - RETURN
  rm -f "${dst}"
  return "${status}"
}
