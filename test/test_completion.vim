" Insert mode completion, see :h unicode-completion
scriptencoding utf-8
call SetupPlugin()

function! TearDown() abort
  set ignorecase& completeopt&
  unlet! g:Unicode_CompleteName g:Unicode_ShowPreviewWindow
endfunction

function! Test_unicode_name() abort
  let res = Complete('AE', 'unicode#CompleteUnicode')
  call assert_true(index(res.words, 'Æ') > -1)
  let res = Complete('foo euro', 'unicode#CompleteUnicode')
  call assert_equal('foo ' . res.words[0], res.line)
  let item = res.items[index(res.words, '€')]
  call assert_match('^U+20AC\tEURO SIGN(=e Eu.*) &euro; ''€''$', item.abbr)
endfunction

function! Test_unicode_no_duplicates() abort
  let words = Complete('greek', 'unicode#CompleteUnicode').words
  call assert_true(len(words) > 10)
  call assert_equal(len(uniq(sort(copy(words)))), len(words))
endfunction

function! Test_unicode_order() abort
  " names starting with the text, then words starting with it, then the rest
  let words = Complete('sign', 'unicode#CompleteUnicode').words
  call assert_true(index(words, '€') > -1)
  let words = Complete('dia', 'unicode#CompleteUnicode').words
  call assert_equal('¨', words[0])
  call assert_true(index(words, 'ä') > 0)
endfunction

function! Test_unicode_codepoint() abort
  let res = Complete('U+C6', 'unicode#CompleteUnicode')
  call assert_equal('Æ', res.words[0])
  call assert_equal('Æ', res.line)
  call assert_equal(['€'], Complete('U+20ac', 'unicode#CompleteUnicode').words)
endfunction

function! Test_unicode_entity() abort
  let res = Complete('&aelig', 'unicode#CompleteUnicode')
  call assert_equal(['æ'], res.words)
endfunction

function! Test_unicode_text_after_cursor() abort
  let res = Complete('U+20ac', 'unicode#CompleteUnicode', 'xyz')
  call assert_equal('€xyz', res.line)
  let res = Complete('&aelig', 'unicode#CompleteHTMLEntity', 'xyz')
  call assert_equal('&aelig;xyz', res.line)
endfunction

function! Test_unicode_invalid_regex() abort
  for text in ['~', '\(', '&~', '&[a']
    call assert_equal([], Complete(text, 'unicode#CompleteUnicode').words, text)
  endfor
endfunction

function! Test_unicode_empty_line() abort
  let res = Complete('', 'unicode#CompleteUnicode')
  call assert_true(len(res.words) > 100)
endfunction

function! Test_unicode_complete_name() abort
  let g:Unicode_CompleteName = 1
  let res = Complete('U+20AC', 'unicode#CompleteUnicode')
  call assert_equal('EURO SIGN (U+20AC)', res.words[0])
endfunction

function! Test_unicode_preview() abort
  set completeopt=menu
  call assert_equal('', get(Complete('U+20AC', 'unicode#CompleteUnicode').items[0], 'info', ''))
  let g:Unicode_ShowPreviewWindow = 1
  let info = Complete('U+20AC', 'unicode#CompleteUnicode').items[0].info
  call assert_match('€ U+20AC\t&euro;\tEURO SIGN', info)
endfunction

function! Test_digraph() abort
  for [text, expected] in [['a:', 'ä'], ['*X', '×'], ['=e', '€'], ['foo a:', 'foo ä'],
        \ ['ä=e', 'ä€'], ['/\', '×'], ["a'", 'á']]
    let res = Complete(text, 'unicode#CompleteDigraph')
    call assert_equal(expected, res.line, text)
    call assert_equal(1, len(res.words), text)
  endfor
endfunction

function! Test_digraph_special_in_regex() abort
  for [text, expected] in [['a*', 'α'], ['G*', 'Γ'], ['.P', '⋅'], ['A^', 'Â'], ['?2', '≈']]
    let res = Complete(text, 'unicode#CompleteDigraph')
    call assert_equal([unicode#Digraph(text)], res.words, text)
    call assert_equal(expected, res.line, text)
  endfor
endfunction

function! Test_digraph_single_char() abort
  for text in ['a', 'x a', 'ä a', "\ta"]
    let words = Complete(text, 'unicode#CompleteDigraph').words
    call assert_true(index(words, 'ä') > -1, text)
    call assert_equal(-1, index(words, 'Ä'), text)
    call assert_equal(-1, index(words, '€'), text)
  endfor
  " special in a regular expression
  for text in ['~', '\', '[', '*', '.']
    let words = Complete(text, 'unicode#CompleteDigraph').words
    call assert_equal(-1, index(words, '€'), text)
  endfor
endfunction

function! Test_digraph_ignorecase() abort
  " case always has to match
  set ignorecase
  call assert_equal(['ä'], Complete('a:', 'unicode#CompleteDigraph').words)
  call assert_equal(-1, index(Complete('a', 'unicode#CompleteDigraph').words, 'Ä'))
endfunction

function! Test_digraph_does_not_match_decimal() abort
  " no digraph "36", but there are several containing 36 in the value
  let words = Complete('36', 'unicode#CompleteDigraph').words
  call assert_equal(-1, index(words, '€'))
endfunction

function! Test_digraph_empty_line() abort
  let words = Complete('', 'unicode#CompleteDigraph').words
  call assert_true(len(words) > 1000)
endfunction

function! Test_html_entity() abort
  let res = Complete('&ae', 'unicode#CompleteHTMLEntity')
  call assert_equal(['&aelig;'], res.words)
  call assert_equal('&aelig;', res.line)
  call assert_match('U+00E6', res.items[0].abbr)
  let res = Complete('foo &eur', 'unicode#CompleteHTMLEntity')
  call assert_equal('foo &euro;', res.line)
  call assert_true(len(Complete('', 'unicode#CompleteHTMLEntity').words) > 1000)
  for text in ['&~', '&*', '\(']
    call assert_equal([], Complete(text, 'unicode#CompleteHTMLEntity').words, text)
  endfor
endfunction
