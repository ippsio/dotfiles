#!/usr/bin/env zsh
# nodenv / pyenv / rbenv の `init` が出力する内容を、静的テキストとして直書きする。
#
# `eval "$(rbenv init -)"` はシェル起動毎に rbenv のサブプロセスを起こす。
# 実測では init 全体が 150-250ms、うち 90-150ms を `rbenv rehash` が占めた。
# init の出力のうち rehash 以外は固定文字列であり、生成にサブプロセスを要しない。
# rehash は shims 生成時のみ必要で、gem/npm/pip の install 後は各ツール同梱の
# フック（rbenv 1.2.0 以降は本体が rubygems_plugin.rb を同梱する）が自動実行する。
# よって rehash をシェル起動から外し、残りを直書きした。遅延初期化は不要になった。

export NODENV_SHELL=zsh
export PYENV_SHELL=zsh
export RBENV_SHELL=zsh

# shims を PATH 先頭へ置く。
# `00_export.zsh` の `typeset -U path` が重複を先頭優先で排除するため、
# ここで先頭に積めば以降の記述に関わらず shims が最優先で解決される。
path=(
  "$HOME/.nodenv/shims"
  "$HOME/.pyenv/shims"
  "$HOME/.rbenv/shims"
  $path
)

# `<tool> shell <version>` と `<tool> rehash` は親シェルの環境変数を書き換える。
# 実行ファイルは親シェルを変更できないため、シェル関数として定義する。
# 上記2サブコマンド以外は実行ファイルへそのまま委譲する。
nodenv() {
  local command="${1:-}"
  (( $# > 0 )) && shift
  case "$command" in
    rehash|shell) eval "$(command nodenv "sh-$command" "$@")" ;;
    *)            command nodenv "$command" "$@" ;;
  esac
}
pyenv() {
  local command="${1:-}"
  (( $# > 0 )) && shift
  case "$command" in
    rehash|shell) eval "$(command pyenv "sh-$command" "$@")" ;;
    *)            command pyenv "$command" "$@" ;;
  esac
}
rbenv() {
  local command="${1:-}"
  (( $# > 0 )) && shift
  case "$command" in
    rehash|shell) eval "$(command rbenv "sh-$command" "$@")" ;;
    *)            command rbenv "$command" "$@" ;;
  esac
}

# zsh 補完は pyenv のみが同梱する。
# Homebrew のバージョン非依存パス経由で読み込み、pyenv 更新時のパス追従を不要にする。
[[ -r /opt/homebrew/opt/pyenv/completions/pyenv.zsh ]] && source /opt/homebrew/opt/pyenv/completions/pyenv.zsh

eval "$(direnv hook zsh)"
