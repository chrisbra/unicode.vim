" g:Unicode_use_cache = v:false must not create any cache files
scriptencoding utf-8
let g:Unicode_use_cache = v:false
let g:Unicode_no_default_mappings = v:true
let g:Unicode_fuzzy_color = 123
let g:Unicode_data_directory = g:tmp_dir
let g:Unicode_cache_directory = g:tmp_dir . '/cache'
exe 'source' fnameescape(g:test_dir . '/mock/plugin/fzf.vim')
call SetupPlugin()

function! TearDown() abort
  call assert_false(isdirectory(g:Unicode_cache_directory))
  call assert_false(filereadable(g:tmp_dir . '/UnicodeData.vim'))
endfunction

function! Test_no_default_mappings() abort
  for [lhs, mode] in [['<F4>', 'n'], ['<F4>', 'v'], ['<C-X><C-G>', 'i'], ['<C-X><C-Z>', 'i'],
        \ ['<C-X><C-B>', 'i'], ['<C-G><C-F>', 'i'], ['<Leader>un', 'n']]
    call assert_equal('', maparg(lhs, mode), lhs)
  endfor
  call assert_notequal('', maparg('<Plug>(MakeDigraph)', 'n'))
endfunction

function! Test_no_cache_files() abort
  call assert_equal('EURO SIGN', unicode#UnicodeName(8364))
  UnicodeCache
  UnicodeTable
  call assert_match('^Char', getline(1))
endfunction

function! Test_fuzzy_without_cache() abort
  new
  let g:fzf_mock_select = '\tEURO SIGN$'
  call unicode#Fuzzy()
  call assert_true(index(g:fzf_mock_spec.source, "\x1b[38;5;123m€\x1b[0m\tEURO SIGN") > -1)
endfunction
