let g:fzf_layout = {'window': { 'width': 0.95, 'height': 0.95 } }
" " Default fzf layout
" " - Popup window (center of the screen)
" let g:fzf_layout = { 'window': { 'width': 0.9, 'height': 0.6 } }
" " - Popup window (center of the current window)
" let g:fzf_layout = { 'window': { 'width': 0.9, 'height': 0.6, 'relative': v:true } }
" " - Popup window (anchored to the bottom of the current window)
" let g:fzf_layout = { 'window': { 'width': 0.9, 'height': 0.6, 'relative': v:true, 'yoffset': 1.0 } }
" " - down / up / left / right
" let g:fzf_layout = { 'down': '40%' }
" " - Window using a Vim command
" let g:fzf_layout = { 'window': 'enew' }
" let g:fzf_layout = { 'window': '-tabnew' }
" let g:fzf_layout = { 'window': '10new' }

" バッファ一覧をfzfで絞り込む
nnoremap ; :Buffers<CR>

" 現在開いてるファイルがgit管理下ならそのディレクトリを、そうでなければ現在のパスを返す。
function! s:GetDir(args0)
  if a:args0 != ''
    if isdirectory(a:args0)
      return a:args0
    else
      throw 'ディレクトリ ['.a:args0.'] っつうのが見つからない。'
    endif
  else
    " NOTE: 通常、git管理されたフォルダのサブフォルダで `git rev-parse --show-toplevel` とすると、gitのルートディレクトリが取得できると思うのですが、
    " git difftoolコマンドから起動されたnvimの場合(?)
    " system('cd ' . expand('%:h') . '; git rev-parse --show-toplevel 2>/dev/null' の結果として expand('%:h') 相当の値しか得られないという現象が発生しました。
    " そうした状況においても
    " system('cd ' . expand('%:h') . '; git rev-parse --git-dir 2>/dev/null'       の結果は、正しいgitルートディレクトリの.gitフォルダの絶対パスが得られました。
    " そのためここでは `git rev-parse --git-dir` に頼ることにしました。
    let s:dot_git = system('cd ' . expand('%:h') . '; git rev-parse --git-dir 2>/dev/null')
    if s:dot_git == ''
      return expand('%:p:h')
    else
      let s:git_root = fnamemodify(s:dot_git, ':h')
      return s:git_root
    endif
  endif
endfunction

"nnoremap <silent> ' :<C-u>:BLinesWithPreview  def <CR>
"nnoremap <silent> ? :<C-u>:BLinesWithPreview<CR>
" NOTE: ここでのシングルクォートによるremapは、
" ハイライト一覧の閲覧「:so $VIMRUNTIME/syntax/hitest.vim」実行時にバッティングします。
" ハイライト一覧を見たい場合、このnnoremap は一旦コメントアウトしましょう...。
nnoremap <silent> ' :<C-u>:BLinesWithPreview<CR>
command! -bang -nargs=* BLinesWithPreview
      \ call fzf#vim#grep(
      \   'rg '
      \     . '--color=never '
      \     . '--with-filename '
      \     . '--line-number '
      \     . '--no-heading '
      \     . '--smart-case . '.fnameescape(expand('%:p')),
      \   0,
      \   fzf#vim#with_preview(
      \     {
      \       'options': '--prompt="' . expand('%:p:h') . ' > " '
      \         . '--info=inline '
      \         . '--layout reverse '
      \         . '--query '.shellescape(<q-args>) . ' '
      \         . '--with-nth=2.. '
      \         . '--nth=2.. '
      \         . '--delimiter=":"'
      \     },
      \     'down:60%'
      \   )
      \ )

" ファイル名の一覧をfzfで絞り込む
nnoremap <F9> :FzfFiles<CR>
nnoremap <C-p> :FzfFiles<CR>
"command! -bang -nargs=? -complete=dir FzfFiles
"      \ call fzf#run(
"      \   fzf#vim#with_preview(
"      \     fzf#wrap(
"      \       {
"      \         'dir': s:GetDir(<q-args>),
"      \         'source': 'rg '
"      \           .'--color=never '
"      \           .'--files '
"      \           .'--no-ignore '
"      \           .'--hidden '
"      \           .'--binary '
"      \           .'--glob !.git/ '
"      \           .'--glob !.DS_Store '
"      \           .'--sort=path'
"      \       }
"      \     ),
"      \     'down:60%'
"      \   )
"      \ )

command! -bang -nargs=? -complete=dir FzfFiles
      \ call fzf#run(
      \   fzf#vim#with_preview(
      \     fzf#wrap({ 'dir': s:GetDir(<q-args>), 'source': 'fd-all-exclude-dotgit' }),
      \     'down:60%'
      \   )
      \ )

function! s:EditFile(args0)
  let l:list = split(a:args0[0], ':')
  execute 'edit +' . l:list[1] . ' ' . l:list[0]
endfunction

" ファイルの内容をgit-grep、及びripgrepで検索して、さらにfzfで絞り込む
" 引数 a:bang が 0 の場合、この関数は rg にリテラル検索 (-F) をさせる。1 の場合、正規表現検索をさせる。
" この関数は、rg に隠しファイルとシンボリックリンク先も検索させ、.git ディレクトリを検索対象から除かせる。
" 引数 a:no_ignore が 0 の場合、この関数は rg に --ignore-vcs を付けて、.gitignore 等の ignore ファイルを尊重させる。
" 1 の場合、この関数は rg に --ignore-vcs を付けず、ignore ファイルを無視して全ファイルを検索させる。
" この関数は、rg に --vimgrep 既定の「ファイル:行番号:内容」形式で出力させる。s:EditFile と fzf の --delimiter が、コロン区切りを前提とするからだ。
" この関数は、検索パターンを -e で rg に渡す。- で始まるパターンを、rg がフラグと誤認しないようにするためだ。
function! s:Grep(bang, no_ignore, args)
  call fzf#run({
  \   'source': 'rg --hidden --no-ignore --follow --glob ' . shellescape('!.git') . ' --glob ' . shellescape('!.git/*')
  \   . (a:no_ignore ? '' : ' --ignore-vcs')
  \   . ' --color=always --vimgrep --no-column '
  \   . (a:bang ? '' : '-F ') . '-e ' . shellescape(a:args),
  \   'sink*': function('s:EditFile'),
  \   'options': '-m'
  \   . ' --delimiter=":" '
  \   . ' --tabstop=3 '
  \   . ' --style=minimal '
  \   . ' --ansi '
  \   . ' --prompt ' . shellescape('fzf.vim.vim Grep' . (a:no_ignore ? 'All' : '') . (a:bang ? '!(regex)' : '(literal)') . ' (' . a:args . ') > ') . ' '
  \   . ' --info=inline '
  \   . ' --layout reverse '
  \   . ' --with-nth=1.. '
  \   . ' --nth=1.. '
  \   . ' --highlight-line '
  \   . ' --no-hscroll '
  \   . ' --bind "tab:execute(git_pull_request_open_by_file_line {2} {3})" '
  \   . ' --bind "ctrl-_:toggle-preview" '
  \   . ' --preview "git_blame_colored {1} {2} ' . shellescape(a:args) . ' {q}"'
  \   . ' --preview-window "bottom,60%,border-top,~3,+{1}+3/2" ',
  \   'window': { 'width': 0.95, 'height': 0.99 }
  \   })
endfunction

" :Grep  foo → リテラル検索 (-F)。.gitignore 等の ignore ファイルを尊重する。
" :Grep! foo → 正規表現検索。.gitignore 等の ignore ファイルを尊重する。
command! -bang -nargs=* Grep call s:Grep(<bang>0, 0, <q-args>)

" :GrepAll  foo → リテラル検索 (-F)。.gitignore 等の ignore ファイルを無視する。
" :GrepAll! foo → 正規表現検索。.gitignore 等の ignore ファイルを無視する。
command! -bang -nargs=* GrepAll call s:Grep(<bang>0, 1, <q-args>)

function! s:open_file(file) abort
  execute 'edit' fnameescape(a:file)
endfunction

" 選択行の2列目（コミットハッシュ）のコミットを、vim-fugitive の :Gedit で開く。
" 複数選択した場合、1件目を現在のウィンドウに開き、2件目以降を新しいタブに開く。
" 2列目がコミットハッシュでない行（git_deepblame の見出し行・区切り線）は無視する。
function! s:GitShowCommit(lines) abort
  if exists(':Gedit') != 2
    return s:warn('vim-fugitive が読み込まれていないため、コミットを開けません。')
  endif
  let l:hashes = []
  for l:line in a:lines
    " fzf の --ansi が色を除かなかった場合に備え、エスケープシーケンスを除いてから分割する。
    let l:fields = split(substitute(l:line, '\e\[[0-9;]*[mK]', '', 'g'), "\t")
    if len(l:fields) >= 2 && l:fields[1] =~# '^\x\{7,40}$' && index(l:hashes, l:fields[1]) < 0
      call add(l:hashes, l:fields[1])
    endif
  endfor
  for l:i in range(len(l:hashes))
    execute (l:i == 0 ? 'Gedit ' : 'Gtabedit ') . l:hashes[l:i]
  endfor
endfunction

" 現在のバッファのファイルについて、検索語を追加・削除したコミットを git_deepblame で探し、fzf で絞り込む。
" enter は、選択行のコミットを s:GitShowCommit で開く。
command! -bang -nargs=* GitDeepblame
  \ call fzf#run({
  \   'source': 'git_deepblame ' . shellescape(<q-args>) . ' -- ' . shellescape(expand('%:p')),
  \   'sink*': function('s:GitShowCommit'),
  \   'options': '-m'
  \   . ' --delimiter="\t" '
  \   . ' --tabstop=3 '
  \   . ' --ansi '
  \   . ' --prompt "fzf.vim.vim GitDeepblame > " '
  \   . ' --info=inline '
  \   . ' --layout reverse '
  \   . ' --with-nth=1.. '
  \   . ' --nth=1.. '
  \   . ' --bind "tab:execute(git_pull_request_open_by_file_line {2} {3})" '
  \   . ' --bind "ctrl-_:toggle-preview" ',
  \   'window': { 'width': 0.95, 'height': 0.99 }
  \   })

function! s:warn(message) abort
    echohl WarningMsg
    echomsg a:message
    echohl None
    return 0
endfunction

function! s:fzf_bufopen(e) abort
    let list = split(a:e)
    if len(list) < 4
        return
    endif

    let [linenr, col, file_text] = [list[1], list[2]+1, join(list[3:])]
    let lines = getbufline(file_text, linenr)
    let path = file_text
    if empty(lines)
        if stridx(join(split(getline(linenr))), file_text) == 0
            let lines = [file_text]
            let path = bufname('%')
        elseif filereadable(path)
            let lines = ['buffer unloaded']
        else
            " Skip.
            return
        endif
    endif

    execute 'e '  . path
    call cursor(linenr, col)
endfunction

function! s:fzf_yank_sink(e) abort
    let @" = a:e
    echohl ModeMsg
    echo 'Yanked!'
    echohl None
endfunction

function! s:fzf_messages_source() abort
    return split(call('execute', ['messages']), '\n')
endfunction

function! s:fzf_messages(bang) abort
    let s:source = 'messages'
    call fzf#run(fzf#wrap('messages', {
                \ 'source':  s:fzf_messages_source(),
                \ 'sink':    function('s:fzf_yank_sink'),
                \ 'options': '+m --prompt "Messages> "',
                \ }, a:bang))
endfunction

command! -bang Messages call <SID>fzf_messages(<bang>0)

function! s:fzf_open_quickfix_item(e) abort
    let line = a:e
    let filename = fnameescape(split(line, ':\d\+:')[0])
    let linenr = matchstr(line, ':\d\+:')[1:-2]
    let colum = matchstr(line, '\(:\d\+\)\@<=:\d\+:')[1:-2]
    execute 'e ' . filename
    call cursor(linenr, colum)
endfunction

function! s:fzf_quickfix_to_grep(v) abort
    return bufname(a:v.bufnr) . ':' . a:v.lnum . ':' . a:v.col . ':' . a:v.text
endfunction

function! s:fzf_get_quickfix() abort
    return map(getqflist(), 's:fzf_quickfix_to_grep(v:val)')
endfunction

function! s:fzf_quickfix(bang) abort
    let s:source = 'quickfix'
    let items = s:fzf_get_quickfix()
    if len(items) == 0
        call s:warn('No quickfix items!')
        return
    endif
    call fzf#run(fzf#wrap('quickfix', {
                \ 'source': items,
                \ 'sink':   function('s:fzf_open_quickfix_item'),
                \ 'options': '--layout=reverse-list --prompt "Quickfix> "'
                \ }, a:bang))
endfunction

function! s:fzf_get_location_list() abort
    return map(getloclist(0), 's:fzf_quickfix_to_grep(v:val)')
endfunction

function! s:fzf_location_list(bang) abort
    let s:source = 'location_list'
    let items = s:fzf_get_location_list()
    if len(items) == 0
        call s:warn('No location list items!')
        return
    endif
    call fzf#run(fzf#wrap('location_list', {
                \ 'source': items,
                \ 'sink':   function('s:fzf_open_quickfix_item'),
                \ 'options': '--layout=reverse-list --prompt "LocationList> "'
                \ }, a:bang))
endfunction

command! -bang Quickfix call s:fzf_quickfix(<bang>0)
command! -bang LocationList call s:fzf_location_list(<bang>0)

function! s:fzf_yank_register(line) abort
    call setreg('"', getreg(a:line[7]))
    echohl ModeMsg
    echo 'Yanked!'
    echohl None
endfunction

function! s:fzf_get_registers() abort
    return split(call('execute', ['registers']), '\n')[1:]
endfunction

function! s:fzf_registers(bang) abort
    let s:source = 'registers'
    let items = s:fzf_get_registers()
    if len(items) == 0
        call s:warn('No register items!')
        return
    endif
    call fzf#run(fzf#wrap('registers', {
                \ 'source':  items,
                \ 'sink':    function('s:fzf_yank_register'),
                \ 'options': '--layout=reverse-list +m --prompt "Registers> "',
                \ }, a:bang))
endfunction

command! -bang Registers call s:fzf_registers(<bang>0)

" ===
" === Jumps list and Change list
" ===
" from https://github.com/junegunn/fzf.vim/issues/865

function GoTo(jumpline)
  let values = split(a:jumpline, ":")
  execute "e ".values[0]
  call cursor(str2nr(values[1]), str2nr(values[2]))
  execute "normal zvzz"
endfunction

function GetLine(bufnr, lnum)
  let lines = getbufline(a:bufnr, a:lnum)
  if len(lines)>0
    return trim(lines[0])
  else
    return ''
  endif
endfunction

function Getjumps()
    let jumps = []
    let raw_jumps = reverse(copy(getjumplist()[0]))
    for it in raw_jumps
        if bufexists(it.bufnr)
            call add(jumps, it)
        endif
    endfor
    return jumps
endfunction

command! Jumps call Jumps()
function! Jumps()
  " Get jumps with filename added
  let tmp_jump = Getjumps()
  if(tmp_jump == [])
        call s:warn('Empty jump list!')
        return
  endif
  let jumps = map(Getjumps(), 
    \ { key, val -> extend(val, {'fname': getbufinfo(val.bufnr)[0].name }) })

  let jumptext = map(copy(jumps), { index, val -> 
    \ (substitute(val.fname, '^' . expand('$HOME'), '~', '')).':'.(val.lnum).':'.(val.col+1).': '.GetLine(val.bufnr, val.lnum) })
  "let jumptext = map(copy(jumps), { index, val -> 
  "  \ (val.fname).':'.(val.lnum).':'.(val.col+1).': '.GetLine(val.bufnr, val.lnum) })

  call fzf#run(fzf#vim#with_preview(fzf#wrap({
    \ 'source': jumptext,
    \ 'column': 1,
    \ 'options': ['--delimiter', ':', '--bind', 'alt-a:select-all,alt-d:deselect-all,j:down,k:up', '--preview-window', 'bottom,border-top,60%,+{2}'],
    \ 'sink': function('GoTo')})))
endfunction

command! Changes call Changes()
function! Changes()
  let changes  = reverse(copy(getchangelist()[0]))
  if(changes == [])
    call s:warn('Empty change list!')
    return
  endif

  let changetext = map(copy(changes), { index, val -> 
    \ expand('%').':'.(val.lnum).':'.(val.col+1).': '.GetLine(bufnr('%'), val.lnum) })

  call fzf#run(fzf#vim#with_preview(fzf#wrap({
    \ 'source': changetext,
    \ 'column': 1,
    \ 'options': ['--delimiter', ':', '--bind', 'alt-a:select-all,alt-d:deselect-all', '--preview-window', '+{2}-/2'],
    \ 'sink': function('GoTo')})))
endfunction

