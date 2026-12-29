" Cache file and download handling. Downloads use a file:// URL.
scriptencoding utf-8
" some special characters in the directory names
let s:dir = g:tmp_dir . '/with space #1'
let g:Unicode_data_directory = s:dir . '/data'
let g:Unicode_cache_directory = s:dir . '/cache'
let g:source_file = g:tmp_dir . '/source.txt'
let g:Unicode_URL = 'file://' . (g:tmp_dir =~# '^/' ? '' : '/') . substitute(g:source_file, '\\', '/', 'g')
let g:test_no_data = 1
call SetupPlugin()
let s:data = s:dir . '/data/UnicodeData.txt'
let s:cache = s:dir . '/cache/UnicodeData.vim'
let s:table = s:dir . '/cache/UnicodeTable.txt'

function! SetUp() abort
  if !executable('curl')
    throw 'Skipped: needs curl'
  endif
  call writefile(readfile(g:data_source, 'b'), g:source_file, 'b')
  silent UnicodeDownload!
endfunction

function! Test_download() abort
  " missing directories are created
  call assert_equal(readfile(g:source_file), readfile(s:data))
  call assert_equal(1, winnr('$'))
  call assert_equal('EURO SIGN', unicode#UnicodeName(8364))
endfunction

function! Test_download_updates_data() abort
  call assert_equal('Character not found', unicode#UnicodeName(0x0378))
  UnicodeCache
  call writefile(['table'], s:table)
  call writefile(readfile(g:source_file) + ['0378;SOME NEW CHAR;Lu;0;L;;;;;N;;;;;'], g:source_file)
  silent UnicodeDownload!
  call assert_false(filereadable(s:cache))
  call assert_false(filereadable(s:table))
  call assert_equal('SOME NEW CHAR', unicode#UnicodeName(0x0378))
endfunction

function! Test_download_failure() abort
  call delete(g:source_file)
  call delete(s:data)
  call assert_equal(0, unicode#Download(1, 1))
  call assert_equal(1, winnr('$'))
endfunction

function! Test_download_corrupt() abort
  call writefile(['<html>not found</html>'], g:source_file)
  call assert_equal(0, unicode#Download(1, 1))
  call assert_equal(1, winnr('$'))
endfunction

function! Test_UnicodeCache() abort
  call delete(s:cache)
  UnicodeCache
  call assert_true(filereadable(s:cache))
  let lines = readfile(s:cache)
  call assert_true(index(lines, "let unicode#unicode#data[0x20AC] = 'EURO SIGN'") > -1)
  " re-creates an existing cache file
  call writefile(repeat(['" broken cache'], 20), s:cache)
  UnicodeCache
  call assert_equal(lines, readfile(s:cache))
endfunction
