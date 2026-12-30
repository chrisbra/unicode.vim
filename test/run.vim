" Test runner for unicode.vim, needs nothing but Vim:
"
"   vim -Nu NONE -i NONE -es -S test/run.vim
"
" Every test_*.vim file is run in its own Vim process, because the plugin
" reads most of its configuration only once. A test is a global function whose
" name starts with Test_, it uses the assert_*() functions.  Throw an exception
" that starts with "Skipped: " to skip a test.  If defined, SetUp() and
" TearDown() are called around each test.
"
" Environment variables:
"   UNICODE_TEST_FILTER  only run test files matching this pattern
"   UNICODE_TEST_DATA    UnicodeData.txt to use instead of the small extract
"                        in test/data
set nocompatible encoding=utf-8 nomore noswapfile
scriptencoding utf-8

if has('win32')
  " do not depend on $SHELL, e.g. when started from a Git Bash
  set shell=cmd.exe shellcmdflag=/c shellquote= shellxquote=( shellredir=>%s\ 2>&1
endif

let g:test_dir = expand('<sfile>:p:h')
let g:repo_dir = fnamemodify(g:test_dir, ':h')

function! s:Finish(lines, failed) abort
  enew!
  call setline(1, a:lines)
  %print
  if a:failed
    cquit!
  endif
  qall!
endfunction

" Parent: run each test file in a child process {{{1
function! s:RunAll() abort
  let output = []
  let failed = 0
  let result = tempname()
  let $UNICODE_TEST_RESULT = result
  let files = sort(split(glob(g:test_dir . '/test_*.vim'), "\n"))
  call filter(files, 'fnamemodify(v:val, ":t") =~# $UNICODE_TEST_FILTER')
  for file in files
    let $UNICODE_TEST_FILE = file
    call delete(result)
    " --not-a-term: without it input() is skipped by Vim versions with GUI support
    let cmd = [v:progpath, '--not-a-term', '-Nu', 'NONE', '-i', 'NONE', '-es', '-S', g:test_dir . '/run.vim']
    let out = system(join(map(cmd, 'shellescape(v:val)')))
    let lines = filereadable(result) ? readfile(result) : []
    call add(output, fnamemodify(file, ':t'))
    let output += map(copy(lines), '"  " . v:val')
    if empty(lines) || lines[-1] !=# 'DONE'
      let failed += 1
      let output += ['  FAIL  test process died'] + split(out, "\n")
    endif
    let failed += len(filter(lines, 'v:val =~# "^FAIL"'))
  endfor
  if empty(files)
    let failed = 1
    call add(output, 'No test files found')
  endif
  call add(output, failed ? failed . ' test(s) FAILED' : 'ALL TESTS PASSED')
  call s:Finish(filter(output, 'v:val !=# "  DONE"'), failed)
endfunction

" Child: run all tests of a single file {{{1
" Directory for the data and cache files, removed afterwards.
let g:tmp_dir = tempname()
let g:data_source = empty($UNICODE_TEST_DATA)
      \ ? g:test_dir . '/data/UnicodeData.txt' : $UNICODE_TEST_DATA

function! SetupPlugin() abort
  " Load the plugin, call this from the test file after setting any g:Unicode_*
  " variables that are needed.
  if !isdirectory(g:tmp_dir)
    call mkdir(g:tmp_dir, 'p')
  endif
  let g:Unicode_data_directory = get(g:, 'Unicode_data_directory', g:tmp_dir)
  let g:Unicode_cache_directory = get(g:, 'Unicode_cache_directory', g:tmp_dir)
  if !get(g:, 'test_no_data')
    call writefile(readfile(g:data_source, 'b'),
          \ g:Unicode_data_directory . '/UnicodeData.txt', 'b')
  endif
  let &runtimepath = g:repo_dir . ',' . &runtimepath
  runtime plugin/unicode.vim
endfunction

function! Complete(text, func, ...) abort
  " Type a:text in a new buffer and call completion function a:func. Optional
  " argument: text after the cursor.  Returns the offered items and the
  " resulting line.
  if !exists('*complete_info')
    throw 'Skipped: needs complete_info()'
  endif
  let s:items = []
  new
  call setline(1, a:0 ? a:1 : '')
  try
    exe 'norm! 0i' . a:text . "\<C-R>=" . a:func . "()\<CR>\<C-R>=GrabItems()\<CR>\<Esc>"
    return {'items': s:items, 'words': map(copy(s:items), 'v:val.word'),
          \ 'line': getline(1)}
  finally
    bwipe!
  endtry
endfunction

function! GrabItems() abort
  let s:items = complete_info(['items']).items
  return ''
endfunction

function! Names(list) abort
  return map(copy(a:list), 'v:val.name')
endfunction

function! s:RunTest(name) abort
  let v:errors = []
  let skipped = ''
  try
    if exists('*SetUp')
      call SetUp()
    endif
    exe 'call ' . a:name . '()'
  catch /^Skipped: /
    let skipped = v:exception
  catch
    call add(v:errors, v:exception . ' @ ' . v:throwpoint)
  endtry
  try
    if exists('*TearDown')
      call TearDown()
    endif
  catch
    call add(v:errors, 'TearDown: ' . v:exception)
  endtry
  silent! only!
  silent! %bwipe!
  if !empty(v:errors)
    return ['FAIL  ' . a:name] + map(copy(v:errors), '"        " . v:val')
  endif
  return [empty(skipped) ? 'ok    ' . a:name : 'skip  ' . a:name . ' (' . skipped . ')']
endfunction

function! s:RunFile(file) abort
  let result = []
  try
    exe 'source' fnameescape(a:file)
    let tests = map(split(execute('function /^Test_'), "\n"),
          \ 'matchstr(v:val, ''Test_\w\+'')')
    if empty(tests)
      call add(result, 'FAIL  no tests found')
    endif
    for test in sort(tests)
      let result += s:RunTest(test)
    endfor
  catch
    call add(result, 'FAIL  ' . v:exception . ' @ ' . v:throwpoint)
  endtry
  call delete(g:tmp_dir, 'rf')
  call writefile(result + ['DONE'], $UNICODE_TEST_RESULT)
  qall!
endfunction

" }}}1
if empty($UNICODE_TEST_FILE)
  call s:RunAll()
else
  call s:RunFile($UNICODE_TEST_FILE)
endif
" vim: et sw=2 fdm=marker
