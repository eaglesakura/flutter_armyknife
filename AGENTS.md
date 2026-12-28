# `@flutter_armyknife/`

このファイルのディレクトリが、`@flutter_armyknife` の参照で解決されるルートディレクトリである。

## 重要ファイル構成

```text
@flutter_armyknife/
├── README.md                 # プロジェクト概要（英語）
├── README.ja.md              # プロジェクト概要（日本語）
├── AGENTS.md                 # Cloud Agent / Agent 向け案内
├── pubspec.yaml              # Dart workspace ルート（24 パッケージ）
├── analysis_options.yaml     # 共有静的解析設定
├── apm.yml                   # APM パッケージ定義（リポジトリルートが APM パッケージ）
├── .mise.toml                # Flutter / APM / Node.js / Python のツールピン
├── .cursor/
│   ├── environment.json      # Cloud Agent 環境定義
│   └── Dockerfile            # Ubuntu 26.04 + mise
├── scripts/mise/             # Cloud Agent 起動スクリプト
└── .apm/skills/              # Agent 向け SKILL（flutter-use-*、16 件）
```

## APM SKILL

本リポジトリルートは APM パッケージ（`name: flutter-armyknife`）である。
`.apm/skills/` の 16 SKILL は、利用側へ配布する正本であり、同時にこのリポジトリで開発する対象でもある。

```text
.apm/skills/
├── flutter-use-async-notify2/
├── flutter-use-flutter-riverpod-watch-plus/
├── flutter-use-future-context2/
├── flutter-use-future-context2-hooks/
├── flutter-use-logger/
├── flutter-use-logger-flutter/
├── flutter-use-logger-grinder/
├── flutter-use-riverpod-container-async/
├── flutter-use-riverpod-container-async-test/
├── flutter-use-riverpod-container-builder/
├── flutter-use-route-lifecycle-detector/
├── flutter-use-state-stream/
├── flutter-use-state-stream-riverpod/
├── flutter-use-task-queue/
├── flutter-use-test-context/
└── flutter-use-time/
```

自身の SKILL を編集するときは、正本の `.apm/skills/` を直す。
環境へ入るコピーは GitHub の `main` から取得する。

## Cloud Agent 環境

Cloud Agent は Ubuntu で `.cursor/Dockerfile` をビルドし、install で `scripts/mise/cloud-agent-install.sh` を実行する。
boot ごとの `start` は `scripts/mise/cloud-agent-start.sh` で、user-scope の APM パッケージを `main` 最新へ更新する。
ワークスペースは `CURSOR_WORKSPACE` を優先する。

ツールの正本はルート `.mise.toml`。

* `flutter` `3.50.0` は CI と同じ版を維持する
* `apm` は `0.40.1`
* Markdown 検査用に Node.js `26.15.1` と `markdownlint-cli2` `0.25.0`
* SKILL 検証用に Python `3.14.11` と PyYAML `6.0.5`

`mise` で扱えない OS パッケージだけを Dockerfile の `apt` で入れる。

```bash
mise trust
mise install
dart pub get
bash scripts/mise/cloud-agent-install.sh
```

## APM の導入と二重の役割

ルート `apm.yml`（`flutter-armyknife` `0.1.0`）と `.apm/skills/` の 16 SKILL は、利用側へ配布する APM パッケージの正本であり、同時にこのリポジトリで開発する対象でもある。

`apm install <package>` をリポジトリルートで実行すると、解決結果がルート `apm.yml` へ書き込まれる。
外部パッケージをルート `apm.yml` へ直接足してはいけない。利用側へ意図しない依存が伝播する。
ルート `apm.yml` と `.apm/` は直接書き換えない。

環境用の導入は user-scope の `apm install -g --target cursor` で行う。
書き込み先は `~/.apm/` であり、ルート `apm.yml` と `.apm/` は変更しない。
`cat > apm.yml` による YAML 生成や `.apm-local/` 経由のローカル展開は使わない。

導入するパッケージはすべて `#main` である。

* `eaglesakura/flutter_armyknife#main`
* `eaglesakura/agent-skills/packages/agent-creator#main`
* `eaglesakura/agent-skills/packages/agentic-workspace#main`
* `eaglesakura/agent-skills/packages/coding-xm3#main`
* `eaglesakura/agent-skills/packages/cursor-extensions#main`
* `eaglesakura/agent-skills/packages/github#main`
* `eaglesakura/agent-skills/packages/ohitorisama#main`
* `eaglesakura/agent-skills/packages/flutter#main`

APM 0.40.1 の user-scope では、SKILL は `~/.agents/skills/` へ、command は `~/.cursor/commands/` へ展開される。

再実行:

```bash
bash scripts/mise/apm-install-env.sh
mise run armyknife:apm:install:env
mise run armyknife:cloud:apm:install
```

`apm` 0.30 以降は、credential を含む `url.*.insteadOf` があると GitHub 依存の取得を拒否する。
Cloud Agent はその rewrite を git 設定へ書く。対象は `https` / `http` と `ssh` / `git+ssh` の双方である。
`scripts/mise/apm-run.sh` が、`apm` プロセスにだけその rewrite を外した git 設定を渡す。
手動でも `apm install` を直接叩かず、上記コマンドを使う。

既存の `armyknife:apm:install` はプロジェクト向け（`.vscode/tasks.json` からも利用）であり、Cloud Agent の再実行には使わない。

導入後の `git status` で、ルート `apm.yml` と `.apm/` に差分が出てはいけない。
`apm_modules/`、`apm.lock.yaml`、`.agents/`、`.cursor/` 配下の生成物はコミットしない。

## 検証

CI と同じ Flutter / Dart 検証は、各パッケージディレクトリで次を実行する。

```bash
dart pub get
dart analyze --fatal-infos --fatal-warnings
dart format --set-exit-if-changed ./lib/
dart format --set-exit-if-changed ./test/
flutter test ./test/
```

Markdown と環境導入の確認:

```bash
bash -n scripts/mise/apm-run.sh
bash -n scripts/mise/apm-install-env.sh
bash -n scripts/mise/cloud-agent-install.sh
bash -n scripts/mise/cloud-agent-start.sh
bash -n scripts/mise/python-packages-install.sh
markdownlint-cli2 AGENTS.md
bash scripts/mise/apm-install-env.sh
git status --short
```

`bash scripts/mise/apm-install-env.sh` は 2 回実行しても成功し、同じ SKILL が揃うこと。
`~/.agents/skills/` に本リポジトリの 16 SKILL と外部パッケージの主要 SKILL があること。
