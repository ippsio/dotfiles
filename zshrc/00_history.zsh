#!/usr/bin/env zsh

# history
HISTFILE=$HOME/.zsh_history
HISTSIZE=10000 # メモリに保存される履歴の件数
SAVEHIST=10000 # 履歴ファイルに保存される履歴の件数

# 引数 $1 の複数行コマンドを、同じ意味の1行コマンドに変換して標準出力に出す。
# 1行コマンドと元のコマンドの構文解析結果が一致しない場合、何も出力せず 1 を返す。
# ヒアドキュメントや行中コメントを含むコマンドは、1行にすると意味が変わるため、1 を返す。
# クォート内の改行は、意味を保つために1行コマンド内に残す。
_hist_to_oneline() {
  local cmd=${1//$'\\\n'/}
  local -a words out
  local w prev=';'
  # (z) は、改行を ; という1語に変換する。
  words=(${(z)cmd})
  for w in $words; do
    # 以下の語の直後の ; は、1行コマンドでは構文エラーか冗長になるため、1行コマンドに入れない。
    if [[ $w == ';' && $prev == (';'|';;'|';&'|';|'|'do'|'then'|'else'|'in'|'{'|'('|'|'|'&&'|'||') ]]; then
      continue
    fi
    out+=$w
    prev=$w
  done
  [[ ${out[-1]} == ';' ]] && out[-1]=()
  local oneline=${(j: :)out}

  # 両方を関数本体として zsh に構文解析させ、正規化された本体の一致で意味の同一性を判定する。
  local ok=0
  { functions[_hist_orig]=$cmd && functions[_hist_oneline]=$oneline } 2>/dev/null \
    && [[ $functions[_hist_orig] == $functions[_hist_oneline] ]] \
    && ok=1
  unfunction _hist_orig _hist_oneline 2>/dev/null
  (( ok )) || return 1
  print -r -- "$oneline"
}

# 先頭が ';;' で始まるコマンドは、履歴に追加しない。
# 複数行コマンドは、1行に変換できれば1行コマンドを履歴に追加し、元の複数行は追加しない。
# 1行に変換できない複数行コマンドは、履歴に追加しない。
zshaddhistory() {
  [[ $1 == ';;'* ]] && return 1
  # zsh は $1 の末尾に改行を付けて渡すため、末尾の改行を除いてから判定する。
  local cmd=${1%$'\n'}
  [[ $cmd != *$'\n'* ]] && return 0
  local oneline
  oneline=$(_hist_to_oneline "$cmd") && print -s -r -- "$oneline"
  return 1
}
