# Cloud Agent 用ベースイメージ（Ubuntu 26.04 + mise）。
# ツールのピンはリポジトリ直下の .mise.toml が正とする。
# mise 本体は tar 展開を避け、linux-x64 の生バイナリを SHA256 検証して入れる。

ARG UBUNTU_VERSION=26.04
FROM ubuntu:${UBUNTU_VERSION}

ARG DEBIAN_FRONTEND=noninteractive

# mise 本体。更新時は SHASUMS256.txt の linux-x64 生バイナリ値も合わせて更新する。
ARG MISE_VERSION=v2026.12.20
ARG MISE_SHA256=8136a942406dbe008a5766ee59b796b043ea309aa2836b21b6c0c31eb3fd1144

ENV LANG=C.UTF-8 \
    MISE_YES=1 \
    MISE_DATA_DIR=/opt/mise \
    MISE_CONFIG_DIR=/opt/mise \
    MISE_CACHE_DIR=/opt/mise/cache \
    MISE_TRUSTED_CONFIG_PATHS=/workspace:/opt/armyknife-build:/agent:/agent/repos \
    PATH=/opt/mise/shims:/usr/local/bin:${PATH}

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    git \
    sudo \
    unzip \
    xz-utils \
    zip \
    tmux \
    gzip \
    tar \
    libatomic1 \
    build-essential \
    libglu1-mesa \
    libgtk-3-0 \
    clang \
    cmake \
    ninja-build \
    pkg-config \
  && rm -rf /var/lib/apt/lists/*

# Cloud Agent は ubuntu ユーザで動作する。
# ubuntu 公式イメージは既に ubuntu ユーザを持つため、useradd は必要なときだけ行う。
RUN if ! id ubuntu >/dev/null 2>&1; then \
      useradd -m -s /bin/bash ubuntu; \
    fi \
  && echo 'ubuntu ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/ubuntu \
  && chmod 0440 /etc/sudoers.d/ubuntu

# /root 配下へ入れると USER ubuntu から Permission denied になるため
# /usr/local/bin へ直接インストールする。
RUN set -eu; \
  curl -fsSL "https://github.com/jdx/mise/releases/download/${MISE_VERSION}/mise-${MISE_VERSION}-linux-x64" \
    -o /tmp/mise; \
  echo "${MISE_SHA256}  /tmp/mise" | sha256sum -c -; \
  install -m 755 /tmp/mise /usr/local/bin/mise; \
  rm -f /tmp/mise; \
  mise --version

RUN mkdir -p /opt/mise /opt/armyknife-build \
  && chown -R ubuntu:ubuntu /opt/mise /opt/armyknife-build

RUN printf '%s\n' \
  'export MISE_DATA_DIR=/opt/mise' \
  'export MISE_CONFIG_DIR=/opt/mise' \
  'export MISE_CACHE_DIR=/opt/mise/cache' \
  'export MISE_TRUSTED_CONFIG_PATHS=/workspace:/opt/armyknife-build:/agent:/agent/repos' \
  'export PATH="/opt/mise/shims:/usr/local/bin:${PATH}"' \
  > /etc/profile.d/mise.sh \
  && chmod 644 /etc/profile.d/mise.sh

USER ubuntu
WORKDIR /opt/armyknife-build

COPY --chown=ubuntu:ubuntu .mise.toml ./.mise.toml

RUN mise trust \
  && mise install \
  && mise reshim \
  && flutter --version \
  && dart --version \
  && apm --version \
  && node --version \
  && python3 --version \
  && markdownlint-cli2 --version

WORKDIR /workspace
