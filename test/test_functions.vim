" Public functions, see :h unicode-functions
scriptencoding utf-8
call SetupPlugin()

function! TearDown() abort
  set ignorecase&
endfunction

function! Test_Digraph() abort
  call assert_equal('ä', unicode#Digraph('a:'))
  call assert_equal('€', unicode#Digraph('=e'))
  call assert_equal('×', unicode#Digraph('/\'))
  call assert_equal('α', unicode#Digraph('a*'))
  call assert_equal('', unicode#Digraph('qq'))
endfunction

function! Test_Digraph_needs_two_chars() abort
  for arg in ['', 'a', 'abc']
    call assert_equal('', unicode#Digraph(arg))
  endfor
endfunction

function! Test_UnicodeName() abort
  call assert_equal('EURO SIGN', unicode#UnicodeName(8364))
  call assert_equal('EURO SIGN', unicode#UnicodeName('8364'))
  call assert_equal('GRINNING FACE', unicode#UnicodeName(0x1F600))
  " control chars use the Unicode 1.0 name
  call assert_equal('NULL', unicode#UnicodeName(0))
  call assert_equal('LINE FEED', unicode#UnicodeName(10))
endfunction

function! Test_UnicodeName_ranges() abort
  call assert_equal('CJK Ideograph', unicode#UnicodeName(0x4E2D))
  call assert_equal('Hangul Syllable', unicode#UnicodeName(0xAC01))
  call assert_equal('Private Use Zone', unicode#UnicodeName(0xE001))
  call assert_equal('Ideograph Extension A', unicode#UnicodeName(0x3401))
  call assert_equal('Ideograph Extension B', unicode#UnicodeName(0x20001))
  call assert_equal('<No Character>', unicode#UnicodeName(0xFFFF))
  call assert_equal('Character not found', unicode#UnicodeName(0x0378))
endfunction

function! Test_UnicodeName_ranges_from_data() abort
  " ranges that are only known from UnicodeData.txt
  call assert_equal('CJK Ideograph Extension A', unicode#UnicodeName(0x4DB6))
  call assert_equal('CJK Ideograph Extension D', unicode#UnicodeName(0x2B741))
  call assert_equal('CJK Ideograph Extension G', unicode#UnicodeName(0x30001))
  call assert_equal('Tangut Ideograph', unicode#UnicodeName(0x187F0))
endfunction

function! Test_Regex() abort
  call assert_equal('\%u20ac', tolower(unicode#Regex(8364)))
  call assert_equal('\%U1f600', substitute(unicode#Regex(0x1F600), '\x\+$', '\L&', ''))
  call assert_equal('', unicode#Regex(''))
  for nr in [9, 65, 0xe4, 0x20ac, 0xffff - 2, 0x1f600]
    call assert_equal(1, match('x' . nr2char(nr), unicode#Regex(nr)), 'nr ' . nr)
  endfor
endfunction

function! Test_FindUnicodeBy_value() abort
  for arg in ['8364', 8364, 'U+20AC', 'U+20ac', 'u+20ac', '0x20AC', '0x20ac']
    let list = unicode#FindUnicodeBy(arg)
    call assert_equal(['EURO SIGN'], Names(list), 'arg ' . arg)
  endfor
  let euro = unicode#FindUnicodeBy('8364')[0]
  call assert_equal('€', euro.glyph)
  call assert_equal(8364, euro.dec + 0)
  call assert_equal('0x20AC', euro.hex)
  call assert_equal('&euro;', euro.html)
  call assert_match('=e Eu', euro.dig)
endfunction

function! Test_FindUnicodeBy_name() abort
  call assert_equal(['EURO SIGN'], Names(unicode#FindUnicodeBy('^euro sign$')))
  " result is sorted by codepoint
  let list = unicode#FindUnicodeBy('greek small letter alpha')
  call assert_true(index(Names(list), 'GREEK SMALL LETTER ALPHA') > -1)
  let decs = map(copy(list), 'v:val.dec + 0')
  call assert_true(len(decs) > 1)
  call assert_equal(sort(copy(decs), 'n'), decs)
  call assert_equal([], unicode#FindUnicodeBy('no such name'))
endfunction

function! Test_FindUnicodeBy_optional_keys() abort
  call assert_false(has_key(unicode#FindUnicodeBy('0x1F600')[0], 'dig'))
  call assert_equal('(Byte Order Mark: BOM)', unicode#FindUnicodeBy('U+FEFF')[0].info)
endfunction

function! Test_FindUnicodeBy_empty() abort
  call assert_fails("call unicode#FindUnicodeBy('')", 'Argument is empty')
endfunction

function! Test_FindDigraphBy_value() abort
  for arg in ['8364', 8364, '0x20AC', '0x20ac']
    call assert_equal(['EURO SIGN'], Names(unicode#FindDigraphBy(arg)), 'arg ' . arg)
  endfor
  let euro = unicode#FindDigraphBy('8364')[0]
  call assert_equal('€', euro.glyph)
  call assert_equal(8364, euro.dec + 0)
  call assert_equal('0x20AC', euro.hex)
  call assert_match('=e Eu', euro.dig)
  call assert_equal('&euro;', get(euro, 'html', 'missing'))
endfunction

function! Test_FindDigraphBy_single_char() abort
  " matched as-is and case sensitive
  let names = Names(unicode#FindDigraphBy('A'))
  call assert_true(index(names, 'LATIN CAPITAL LETTER A WITH DIAERESIS') > -1)
  call assert_equal(-1, index(names, 'LATIN SMALL LETTER A WITH DIAERESIS'))
  " special in a regular expression
  let names = Names(unicode#FindDigraphBy('*'))
  call assert_true(index(names, 'GREEK SMALL LETTER ALPHA') > -1)
  call assert_equal(-1, index(names, 'EURO SIGN'))
endfunction

function! Test_FindDigraphBy_single_digit() abort
  let names = Names(unicode#FindDigraphBy('1'))
  call assert_true(index(names, 'SUPERSCRIPT ONE') > -1)
endfunction

function! Test_FindDigraphBy_pattern() abort
  let names = Names(unicode#FindDigraphBy('copy'))
  call assert_equal(['COPYRIGHT SIGN'], filter(names, 'v:val !=# "SOUND RECORDING COPYRIGHT"'))
  let names = Names(unicode#FindDigraphBy('^\Ca'))
  call assert_true(index(names, 'LATIN SMALL LETTER A WITH DIAERESIS') > -1)
  call assert_equal(-1, index(names, 'LATIN CAPITAL LETTER A WITH DIAERESIS'))
  " starts with a digit, but is not a number
  let names = Names(unicode#FindDigraphBy('1S'))
  call assert_equal(['SUPERSCRIPT ONE'], names)
endfunction

function! Test_FindDigraphBy_pattern_matches_digraph_and_name() abort
  " "ss" is a digraph, but also part of unicode names
  let names = Names(unicode#FindDigraphBy('ss'))
  call assert_true(index(names, 'LATIN SMALL LETTER SHARP S') > -1)
  call assert_true(index(names, 'MUSIC SHARP SIGN') == -1)
  call assert_true(len(filter(names, 'v:val =~# "SS"')) > 0, 'names')
endfunction

function! Search(pat, answer) abort
  let g:result = 'unset'
  call feedkeys(':let g:result = unicode#Search(' . string(a:pat) . ")\<CR>" . a:answer, 'xt')
  return g:result
endfunction

function! Test_Search() abort
  call assert_equal(8364, unicode#Search('^euro sign$') + 0)
  let list = unicode#FindUnicodeBy('^greek small letter alpha')
  for nr in [1, 2, len(list)]
    call assert_equal(list[nr - 1].dec, Search('^greek small letter alpha', nr . "\<CR>"))
  endfor
endfunction

function! Test_Search_invalid_answer() abort
  for answer in ['0', '99999', 'foo', '1foo', '']
    call assert_equal('', Search('^greek small letter alpha', answer . "\<CR>"), 'answer ' . answer)
  endfor
endfunction

function! Test_Search_no_match() abort
  call assert_equal('', unicode#Search('no such name'))
  call assert_equal('', unicode#Regex(unicode#Search('no such name')))
endfunction
