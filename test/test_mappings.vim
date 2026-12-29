" Mappings, see :h unicode-mappings
scriptencoding utf-8
let g:mapleader = ','
exe 'source' fnameescape(g:test_dir . '/mock/plugin/fzf.vim')
" user mappings take precedence
inoremap <C-X><C-B> user
call SetupPlugin()

function! SetUp() abort
  new
endfunction

function! TearDown() abort
  unlet! g:Unicode_ConvertDigraphSubset
  set selection&
endfunction

function! Test_default_mappings() abort
  for [lhs, mode, rhs] in [['<F4>', 'n', 'MakeDigraph'], ['<F4>', 'v', 'MakeDigraph'],
        \ ['<C-X><C-G>', 'i', 'DigraphComplete'], ['<C-X><C-Z>', 'i', 'UnicodeComplete'],
        \ ['<C-G><C-F>', 'i', 'UnicodeFuzzy'], [',un', 'n', 'UnicodeSwapCompleteName']]
    call assert_equal('<Plug>(' . rhs . ')', maparg(lhs, mode), lhs)
  endfor
  call assert_equal('user', maparg('<C-X><C-B>', 'i'))
  call assert_notequal('', maparg('<Plug>(UnicodeGA)', 'n'))
  call assert_notequal('', maparg('<Plug>(HTMLEntityComplete)', 'i'))
endfunction

function! Test_MakeDigraph_operator() abort
  " example from the help
  call setline(1, 'a:e:o:u:1Sß/\')
  let @a = 'keep'
  call feedkeys("0\<F4>$", 'xt')
  call assert_equal('äëöü¹ß×', getline(1))
  call assert_equal('keep', @a)
endfunction

function! Test_MakeDigraph_visual() abort
  for sel in ['inclusive', 'exclusive']
    let &selection = sel
    call setline(1, 'a:o:u:')
    call feedkeys('0v' . (sel ==# 'inclusive' ? '3l' : '4l') . "\<F4>", 'xt')
    call assert_equal('äöu:', getline(1), sel)
    call assert_equal(sel, &selection)
  endfor
endfunction

function! Test_MakeDigraph_linewise_and_block() abort
  call setline(1, ['a:', 'o:', 'u:'])
  call feedkeys("ggV\<F4>", 'xt')
  call assert_equal(['ä', 'o:', 'u:'], getline(1, '$'))
  call feedkeys("gg\<F4>j", 'xt')
  call assert_equal(['ä', 'ö', 'u:'], getline(1, '$'))
  call setline(1, ['xa:x', 'xo:x'])
  call deletebufline('%', 3)
  call feedkeys("gg0l\<C-V>jl\<F4>", 'xt')
  call assert_equal(['xäx', 'xöx'], getline(1, '$'))
endfunction

function! Test_MakeDigraph_keeps_other_chars() abort
  call setline(1, 'foo qq a: x')
  call feedkeys("0\<F4>$", 'xt')
  call assert_match('ä x$', getline(1))
  call setline(1, 'qq')
  call feedkeys("0\<F4>$", 'xt')
  call assert_equal('qq', getline(1))
endfunction

function! Test_MakeDigraph_subset() abort
  let g:Unicode_ConvertDigraphSubset = [char2nr('ä'), char2nr('€')]
  call setline(1, 'a:e:=e')
  call feedkeys("0\<F4>$", 'xt')
  call assert_equal('äe:€', getline(1))
endfunction

function! Test_UnicodeGA() abort
  call setline(1, '€')
  nmap ga <Plug>(UnicodeGA)
  call assert_match('EURO SIGN', execute('norm ga'))
  nunmap ga
endfunction

function! Test_toggle_complete_name() abort
  unlet! g:Unicode_CompleteName
  norm ,un
  call assert_equal(1, g:Unicode_CompleteName)
  norm ,un
  call assert_equal(0, g:Unicode_CompleteName)
  norm ,un
  call assert_equal(1, g:Unicode_CompleteName)
endfunction

function! Test_fuzzy() abort
  let g:fzf_mock_select = '\tEURO SIGN$\|\tGRINNING FACE$'
  call feedkeys("i\<C-G>\<C-F>", 'xt')
  call assert_equal(['€', '😀'], sort(split(getline(1), '\zs')))
  call assert_true(index(g:fzf_mock_spec.source, "\x1b[38;5;4m€\x1b[0m\tEURO SIGN") > -1)
endfunction
