# manコマンドの結果をneovimで開く
# not sure why but the -M flag breaks it but it's not required
# Seems like nvim already sets -M when ft=man
man() { /usr/bin/man -P 'col -b | nvim -R -c "set ft=man ts=8 nomod nolist nospell nu" -c "nun <buffer> q" -c "nn q :qa!<CR>" -' $* };

# rg / grep / git grep を実行した時、コマンドの出力を fzf_vim（区切り文字の既定値がコロンの fzf。enter で nvim に開かせる）に渡す。
# 以下の両方を満たす場合だけ、出力を fzf_vim に渡す。どちらかを満たさない場合、コマンドを素通しする。
# 検索結果を一度変数に受けるのは、結果が空の場合に fzf_vim を起動しないためだ。
# ラッパーは fzf の終了コードでなく、検索コマンド自身の終了コードを返す。
# - stdin と stdout の両方が tty である。ユーザーがパイプ・リダイレクトを明示した行では、どちらかが tty でなくなる。
# - 入力されたコマンドラインが1行である。複数行入力（for 文・バックスラッシュ継続等）は素通しする。
autoload -Uz add-zsh-hook
typeset -g _grep_fzf_lastcmd=
# preexec は、受理されたコマンドライン全文（改行を含む）を $1 として受け取る。
_grep_fzf_preexec() { _grep_fzf_lastcmd=$1 }
add-zsh-hook preexec _grep_fzf_preexec
# コマンドラインの先頭が ; である場合、素通しする。fzf を通したくない単発実行の逃げ道とするためだ。
# zsh は先頭の ; を「空コマンド + 区切り」として受理する => ;rg hoge は rg hoge として実行される。
_grep_fzf_applies() {
  [[ -t 0 && -t 1 && "$_grep_fzf_lastcmd" != *$'\n'* && "$_grep_fzf_lastcmd" != \;* ]]
}
rg() {
  if _grep_fzf_applies; then
    # --with-filename と --line-number は、fzf_vim が前提とする「ファイル:行番号:内容」形式を rg に出力させるために付ける。
    # rg は出力先が tty でない場合、デフォルトでファイル名見出しと行番号を省くからだ。
    local out
    out=$(command rg --with-filename --line-number "$@")
    local st=$?
    [[ -n "$out" ]] && print -r -- "$out" | "$HOME/dotfiles/bin/fzf/fzf_vim"
    return $st
  else
    command rg "$@"
  fi
}
grep() {
  if _grep_fzf_applies; then
    # -H と -n は、fzf_vim が前提とする「ファイル:行番号:内容」形式を grep に出力させるために付ける。
    local out
    out=$(command grep -Hn "$@")
    local st=$?
    [[ -n "$out" ]] && print -r -- "$out" | "$HOME/dotfiles/bin/fzf/fzf_vim"
    return $st
  else
    command grep "$@"
  fi
}
git() {
  if [[ "$1" == "grep" ]] && _grep_fzf_applies; then
    # -n は、fzf_vim が前提とする「ファイル:行番号:内容」形式を git grep に出力させるために付ける。
    local out
    out=$(command git grep -n "${@[2,-1]}")
    local st=$?
    [[ -n "$out" ]] && print -r -- "$out" | "$HOME/dotfiles/bin/fzf/fzf_vim"
    return $st
  else
    command git "$@"
  fi
}
