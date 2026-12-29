" Ex commands, see :h unicode-commands
scriptencoding utf-8
call SetupPlugin()

function! NewBuf(text) abort
  new
  call setline(1, a:text)
  call cursor(1, 1)
endfunction

function! Test_UnicodeName_output() abort
  " example from the help
  call NewBuf('€')
  let out = execute('UnicodeName')
  call assert_match('^\_s*''€'' U+20AC Dec:8364 EURO SIGN (=e Eu[^)]*) &euro; /\\%u20ac "\\u20ac"\s*$', out)
endfunction

function! Test_UnicodeName_nerdfont() abort
  call NewBuf('♥')
  let out = execute('UnicodeName')
  call assert_match('U+2665 Dec:9829 BLACK HEART SUIT', out)
  call assert_match('&hearts; &heartsuit; /\\%u2665 "\\u2665" Nerdchar: ''♥'' oct-heart', out)
endfunction

function! Test_UnicodeName_special_chars() abort
  for [char, expected] in [["\t", 'Dec:9 '], [' ', 'Dec:32 SPACE'],
        \ ['>', 'Dec:62 GREATER-THAN SIGN'], ['<', 'Dec:60 LESS-THAN SIGN'],
        \ ["'", 'Dec:39 APOSTROPHE'], [',', 'Dec:44 COMMA'],
        \ ['😀', 'U+1F600 Dec:128512 GRINNING FACE'], ['', "'NUL' U+0000 NULL"]]
    call NewBuf(char)
    call assert_match(expected, execute('UnicodeName'))
    bwipe!
  endfor
  call NewBuf('😀')
  call assert_match('"\\U1f600"', execute('UnicodeName'))
endfunction

function! Test_UnicodeName_combining() abort
  call NewBuf("e\u0301")
  let out = execute('UnicodeName')
  call assert_match('LATIN SMALL LETTER E ', out)
  call assert_match('COMBINING ACUTE ACCENT', out)
  UnicodeName a value
  call assert_equal('101 769', @a)
endfunction

function! Test_UnicodeName_register() abort
  call NewBuf('€')
  UnicodeName a
  call assert_match('^''€'' U+20AC Dec:8364 EURO SIGN', @a)
  for [type, expected] in items({'digraph': '=e Eu', 'd': '=e Eu', 'html': '&euro;',
        \ 'name': 'EURO SIGN', 'regex': '\%u20ac', 'value': '8364'})
    exe 'UnicodeName b' type
    " Vim may know more digraphs for the Euro sign
    call assert_equal(expected, type[0] ==# 'd' ? @b[:4] : @b, type)
  endfor
  UnicodeName /
  call assert_equal('\%u20ac', @/)
endfunction

function! Test_UnicodeName_invalid_args() abort
  call NewBuf('€')
  let @a = 'keep'
  UnicodeName ab
  UnicodeName a foo
  UnicodeName a name bar
  call assert_equal('keep', @a)
endfunction

function! CmdlineComplete(cmd) abort
  " Return all matches when completing the last argument of a:cmd
  call feedkeys(':' . a:cmd . "\<C-A>\<C-B>\"\<CR>", 'xt')
  let prefix = matchstr(a:cmd, '.*\s')
  return split(@:[len(prefix) + 1 :])
endfunction

function! Test_UnicodeName_cmdline_completion() abort
  let regs = CmdlineComplete('UnicodeName ')
  for reg in ['a', '0', '+', '*', '/']
    call assert_true(index(regs, reg) > -1, 'register ' . reg)
  endfor
  call assert_equal(-1, index(regs, '\'))
  call assert_equal(['digraph', 'html', 'name', 'regex', 'value'],
        \ sort(CmdlineComplete('UnicodeName a ')))
  call assert_equal(['regex'], CmdlineComplete('UnicodeName a r'))
  " completing the register must not offer types
  call assert_equal(['a'], CmdlineComplete('UnicodeName a'))
endfunction

function! Test_Digraphs() abort
  let out = execute('Digraphs 8364')
  call assert_match('€ =e Eu.* 8364', out)
  call assert_notmatch('EURO', out)
  call assert_match('€ =e Eu.* 8364.*(EURO SIGN)', execute('Digraphs! 8364'))
  call assert_match('(COPYRIGHT SIGN)', execute('Digraphs! copy'))
  call assert_match('LATIN CAPITAL LETTER A WITH DIAERESIS', execute('Digraphs! A'))
  " without argument: everything
  let out = execute('Digraphs')
  call assert_match('€', out)
  call assert_match('ä', out)
endfunction

function! Test_UnicodeSearch() abort
  for cmd in ['UnicodeSearch', 'SearchUnicode']
    for arg in ['8364', 'U+20AC', '0x20AC', '^euro sign$']
      let out = execute(cmd . ' ' . arg)
      call assert_match('€\tU+20AC Dec:008364\t EURO SIGN (=e Eu.*) &euro;', out)
    endfor
  endfor
endfunction

function! Test_UnicodeSearch_insert() abort
  call NewBuf('ab')
  call feedkeys(":UnicodeSearch! ^greek small letter alpha$\<CR>1\<CR>", 'xt')
  call assert_equal('aαb', getline(1))
  " several numbers, any delimiter, invalid ones are skipped
  call setline(1, '')
  let list = unicode#FindUnicodeBy('^greek small letter o')
  call feedkeys(":UnicodeSearch! ^greek small letter o\<CR>1, 0;2x9999\<CR>", 'xt')
  call assert_equal(list[0].glyph . list[1].glyph, getline(1))
endfunction

function! Test_UnicodeSearch_insert_not_modifiable() abort
  call NewBuf('ab')
  setlocal nomodifiable
  UnicodeSearch! ^euro sign$
  call assert_equal('ab', getline(1))
endfunction

function! Test_DigraphNew_name() abort
  DigraphNew bh latin small.*b with stroke
  call assert_equal(nr2char(0x180), unicode#Digraph('bh'))
  call assert_equal('(bh)', unicode#FindUnicodeBy('U+0180')[0].dig)
endfunction

function! Test_DigraphNew_hex() abort
  " load the digraphs, to verify that the list is updated
  call unicode#FindDigraphBy('8364')
  let out = execute('DigraphNew zd d0')
  call assert_equal('Ð', unicode#Digraph('zd'))
  call assert_match('Digraph zd == Ð U+00D0 LATIN CAPITAL LETTER ETH', out)
  call assert_match('\<zd\>', unicode#FindUnicodeBy('U+D0')[0].dig)
  " not listed by name in UnicodeData.txt
  let out = execute('DigraphNew zc 4e2d')
  call assert_equal('中', unicode#Digraph('zc'))
  call assert_match('U+4E2D CJK Ideograph', out)
endfunction

function! Test_DigraphNew_large_codepoint() abort
  " more than 5 decimal digits
  DigraphNew zg 1f600
  call assert_equal('😀', unicode#Digraph('zg'))
  let list = unicode#FindDigraphBy('0x1F600')
  call assert_equal(['GRINNING FACE'], Names(list))
  call assert_equal(['😀'], map(copy(list), 'v:val.glyph'))
  call assert_equal('(zg)', list[0].dig)
endfunction

function! Test_DigraphNew_short_names() abort
  " table from the help
  for [name, expected] in [['Greek: Sigma', 0x3a3], ['greek: siGma', 0x3a3],
        \ ['Greek: sigma', 0x3c3], ['Greek: final sigma', 0x3c2],
        \ ['Hebrew: shin', 0x5e9], ['imp.*ar.*:al.*', 0x10840]]
    exe 'DigraphNew zz' name
    call assert_equal(nr2char(expected), unicode#Digraph('zz'), name)
  endfor
  call assert_fails('DigraphNew zz Greek: final Sigma', 'not found')
  call assert_fails('DigraphNew zz Hebrew: sheva', 'not found')
  DigraphNew zz hebrew point sheva
  call assert_equal(nr2char(0x5b0), unicode#Digraph('zz'))
endfunction

function! Test_DigraphNew_errors() abort
  call assert_fails('DigraphNew zz', 'Usage')
  call assert_fails('DigraphNew zz latin small letter', 'ambiguous')
  call assert_fails('DigraphNew zz no such name', 'not found')
endfunction

function! Test_UnicodeTable() abort
  let cache = g:tmp_dir . '/UnicodeTable.txt'
  call delete(cache)
  UnicodeTable
  call assert_equal('UnicodeTable.txt', expand('%:t'))
  call assert_match('^Char\s\+Codept\s\+Html\s\+Name (Digraph)\s\+Link', getline(1))
  call assert_equal(len(readfile(g:tmp_dir . '/UnicodeData.txt')) + 1, line('$'))
  call assert_equal(1, search('€') > 0)
  call assert_match('^€\s\+U+20AC\s\+&euro;\s\+EURO SIGN (=e Eu.*)\s*https://.*/20AC/$', getline('.'))
  " sorted by codepoint
  let codes = map(getline(2, '$'), 'str2nr(matchstr(v:val, ''U+\zs\x\+''), 16)')
  call assert_equal(sort(copy(codes), 'n'), codes)
  let lines = getline(1, '$')
  call assert_true(filereadable(cache))
  bwipe!

  " second time from the cache
  UnicodeTable
  call assert_equal(lines, getline(1, '$'))
  call assert_equal(2, winnr('$'))
  " window is reused
  UnicodeTable
  call assert_equal(2, winnr('$'))
endfunction

function! Test_UnicodeTable_regenerate() abort
  let cache = g:tmp_dir . '/UnicodeTable.txt'
  call writefile(['outdated'], cache)
  UnicodeTable
  call assert_equal('outdated', getline(1))
  bwipe!
  UnicodeTable!
  call assert_match('^Char', getline(1))
  call assert_match('^Char', readfile(cache)[0])
endfunction

function! Test_UnicodeTable_older_than_data() abort
  let cache = g:tmp_dir . '/UnicodeTable.txt'
  let data = g:tmp_dir . '/UnicodeData.txt'
  call writefile(['outdated'], cache)
  sleep 1100m
  call writefile(readfile(data, 'b'), data, 'b')
  UnicodeTable
  call assert_match('^Char', getline(1))
endfunction

function! Test_help() abort
  " no duplicate tags and all documented commands and functions exist
  let doc = g:tmp_dir . '/doc'
  call mkdir(doc)
  call writefile(readfile(g:repo_dir . '/doc/unicode.txt'), doc . '/unicode.txt')
  exe 'helptags' fnameescape(doc)
  let tags = map(readfile(doc . '/tags'), 'matchstr(v:val, ''^\S\+'')')
  let cmds = filter(copy(tags), 'v:val[0] ==# ":"')
  let funcs = filter(copy(tags), 'v:val =~# "()$"')
  call assert_equal(7, len(cmds))
  call assert_equal(6, len(funcs))
  call unicode#UnicodeName(1)
  for name in cmds + map(funcs, '"*" . v:val[:-3]')
    call assert_equal(2, exists(name) == 1 ? 2 : exists(name), name)
  endfor
endfunction
